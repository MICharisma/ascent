# frozen_string_literal: true

require "mixing_board/wire_tools"

module AscentMcp
  module Tools
    SCOPES = MixingBoard::Privileges::RESEARCH_WIRE_SCOPES
    SKILLS = MCP::Skill.from_directory(Rails.root.join("mcp/skills")).freeze
    TEXT = { type: "string", pattern: "\\S", maxLength: 2000 }.freeze
    ID = { type: "string", pattern: "^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$" }.freeze
    QUERY = TEXT.merge(maxLength: 160).freeze
    OFFSET = { type: "integer", minimum: 0, maximum: 1_000_000 }.freeze
    OBJECT = { type: "object" }.freeze
    ROWS = { type: "array", items: OBJECT }.freeze

    def self.build(identity, &insufficient_scope)
      tools = definitions
      server = MCP::Server.new(name: "ascent-research", version: "1.0.0", tools: tools, skills: SKILLS,
        instructions: MixingBoard::WireTools::SKILL_INSTRUCTIONS,
        server_context: identity, capabilities: { tools: {}, resources: {} })
      MixingBoard::WireTools.authorize(server, tools, SCOPES, identity, &insufficient_scope)
    end

    def self.object(properties, required = properties.keys)
      { type: "object", properties: properties, required: required, additionalProperties: false }
    end

    def self.definitions
      @definitions ||= begin
        page = object({ results: ROWS, next_offset: OFFSET }, %w[results])
        research = object({ candidacy: OBJECT, approach: OBJECT, stance: { type: [ "object", "null" ] },
          results: ROWS, recent_sources: ROWS, next_offset: OFFSET }, %w[candidacy results])
        source = object({ url: TEXT.merge(maxLength: 2048), archived_url: TEXT.merge(maxLength: 2048),
          title: TEXT.merge(maxLength: 500), published_on: { type: "string", pattern: "^\\d{4}-\\d{2}-\\d{2}$" },
          kind: { type: "string", enum: Communication::KINDS }, summary: TEXT }, %w[url published_on kind])
        evidence = object({ approach_id: ID, stance_id: ID, interpretation: TEXT,
          relation: { type: "string", enum: StanceEvidence::RELATIONS },
          quote: TEXT.merge(maxLength: StanceEvidence::QUOTE_LIMIT), offset_seconds: OFFSET }, %w[approach_id interpretation relation])
        submission = object({ candidacy_id: ID, source: source, evidence: evidence,
          request_id: TEXT.merge(maxLength: 128) }, %w[candidacy_id source request_id])
        [
          tool("find_candidacies", "Search by candidate name and optional place. Compare offices and election dates. Set choose to ask a form-capable client to select one match.",
            object({ query: QUERY, place: QUERY, offset: OFFSET, choose: { type: "boolean" } }, %w[query]), page) do |actor, args|
            choose = args.delete(:choose)
            matches = Catalog.find_candidacies(**args)
            choose && matches[:results].many? ? Tools.choose_candidate(actor, matches) : matches
          end,
          tool("find_approaches", "Search titles of topics, issues, approaches and policies. Returns matching approaches with their policy context.",
            object({ query: QUERY, offset: OFFSET }, %w[query]), page) do |_actor, args|
            Catalog.find_approaches(**args)
          end,
          tool("inspect_research", "List a candidacy’s stances, source counts and recent communications. Add approach_id for its stance and dated evidence including contradictions. A null stance means none is recorded.",
            object({ candidacy_id: ID, approach_id: ID, offset: OFFSET }, %w[candidacy_id]), research) do |_actor, args|
            Catalog.inspect_research(**args)
          end,
          tool("submit_research", "Send one dated source for independent review. Include its title. Optional evidence needs a quote or timestamp and a separate interpretation. Use states for a new stance, or include the existing stance_id. Reuse request_id only for identical retries.",
            submission, object(proposal_id: ID)) do |actor, args|
            unless args[:source].key?(:title)
              answer = actor.input_response("source_title")
              next MixingBoard::WireTools.request_title(actor, site: "Ascent", field: "source.title") unless answer
              title = Tools.answer_value(answer, :title)
              raise ArgumentError, "Supply a source title of at most 500 characters." if title.length > 500
              args[:source][:title] = title
            end
            { proposal_id: WireResearchProposal.submit(actor, **args).id }
          end,
          tool("get_research_status", "Check this Wire’s proposal and any published IDs. Reviewer notes are private.",
            object(proposal_id: ID), object({ status: TEXT, publication: OBJECT }, %w[status])) do |actor, args|
            proposal = WireResearchProposal.owned_by(actor).find(args.fetch(:proposal_id))
            { status: proposal.moderation_status, publication: proposal.publication }.compact
          end
        ] + MixingBoard::WireTools.skill_tools(SKILLS)
      end
    end

    def self.choose_candidate(actor, matches)
      actor.require_client_capability!(:elicitation, :form)
      if (answer = actor.input_response("candidate"))
        id = answer_value(answer, :candidacy_id)
        selected = matches[:results].find { |row| row[:candidacy_id] == id }
        raise ArgumentError, "Candidate choices have changed. Search again." unless selected
        return { results: [ selected ] }
      end
      choices = matches[:results].map do |row|
        { const: row[:candidacy_id], title: row.values_at(:name, :office, :seat, :election, :election_date).compact.join(" · ") }
      end
      MCP::Server::InputRequiredResult.new(input_requests: {
        "candidate" => { method: "elicitation/create", params: { mode: "form", message: "Which candidacy do you mean?",
          requestedSchema: { type: "object", required: [ "candidacy_id" ],
            properties: { candidacy_id: { type: "string", title: "Candidate and election", oneOf: choices } } } } }
      })
    rescue MCP::Server::MissingRequiredClientCapabilityError
      matches
    end

    def self.answer_value(answer, key)
      value = answer[:content][key] if answer.is_a?(Hash) && answer[:action] == "accept" && answer[:content].is_a?(Hash)
      raise ArgumentError, "Selection declined or incomplete. Nothing was submitted." unless value.is_a?(String) && value.present?
      value
    end

    def self.tool(name, description, input, output, &operation)
      MCP::Tool.define(name: name, description: description, input_schema: input, output_schema: output,
        annotations: { read_only_hint: SCOPES.fetch(name) == READ, destructive_hint: false, open_world_hint: false }) do |server_context:, **args|
        result = operation.call(server_context, args)
        next result if result.is_a?(MCP::Server::InputRequiredResult)
        Tools.response(result.as_json)
      rescue ActiveRecord::RecordNotFound
        Tools.response({ error: "Check the public catalog IDs or use a proposal from this Wire." }, error: true)
      rescue ArgumentError => error
        Tools.response({ error: error.message }, error: true)
      end
    end

    def self.response(result, error: false)
      MCP::Tool::Response.new([ { type: "text", text: result.to_json } ], structured_content: result, error: error)
    end
  end
end
