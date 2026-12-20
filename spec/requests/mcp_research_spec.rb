require "rails_helper"

RSpec.describe "Ascent research MCP", type: :request do
  let(:voter) { create(:admin_voter) }
  let(:binding) { VoterRizzBinding.create!(voter: voter, rizz_sub: "ascent-subject", operation_id: SecureRandom.uuid, rizz_session_epoch: 3) }
  let(:config) do
    RizzSignIn::Configuration.new(env: { "RIZZ_OIDC_ISSUER" => "https://speaker.example",
      "RIZZ_OIDC_CLIENT_ID" => "ascent:pilot", "RIZZ_OIDC_CLIENT_SECRET" => "test +&" })
  end
  let(:grant) do
    { "active" => true, "sub" => binding.rizz_sub, "aud" => AscentMcp.resource, "exp" => 1.hour.from_now.to_i,
      "rizz_epoch" => 3, "wire_id" => "dot", "grant_id" => "grant/dot", "wire_label" => "Dot",
      "scope" => "ascent:evidence:write ascent:evidence:read" }
  end
  let(:skill) { Rails.root.join("mcp/skills/ascent-research/SKILL.md").read }
  let(:examples) { skill.scan(/^```json\n(.*?)\n```/m).flatten.map { JSON.parse(it) } }
  let(:submission) { examples.first }
  let!(:candidate) do
    create(:candidacy, id: submission["candidacy_id"], citizen: create(:citizen, first_name: "Dana", last_name: "Okafor", middle_name: nil))
  end
  let!(:approach) do
    create(:approach, id: submission.dig("evidence", "approach_id"), title: "Repeal the bridge toll",
      issue: create(:issue, title: "Bridge funding", topic: create(:topic, title: "Transportation")))
  end
  let(:moderator) { create(:moderator_voter) }

  before do
    allow(RizzSignIn).to receive(:configuration).and_return(config)
    allow(RizzSignIn::HttpClient).to receive(:request) do |request, uri, reject_client_error:|
      expect(uri.to_s).to eq("https://speaker.example/wires/introspect")
      expect(request["Authorization"]).to eq("Basic #{Base64.strict_encode64('ascent%3Apilot:test+%2B%26')}")
      case URI.decode_www_form(request.body)
      when [ [ "token", "dot+token" ] ] then grant
      when [ [ "token", "muse-token" ] ] then grant.merge("wire_id" => "muse", "grant_id" => "grant-muse")
      else { "active" => false }
      end
    end
  end

  def rpc(method, params = {}, token: "dot+token", modern: false)
    headers = { "Accept" => "application/json, text/event-stream", "Content-Type" => "application/json" }
    if modern
      headers["Mcp-Method"] = method
      headers["Mcp-Name"] = params[:name] if params[:name]
      headers["Mcp-Protocol-Version"] = "2026-07-28"
      params = params.merge(_meta: { "io.modelcontextprotocol/protocolVersion" => "2026-07-28",
        "io.modelcontextprotocol/clientCapabilities" => { elicitation: { form: {} } } })
    end
    headers["Authorization"] = "Bearer #{token}" if token
    post "/mcp", headers: headers, params: { jsonrpc: "2.0", id: 1, method: method, params: params }.to_json
    response.parsed_body
  end

  def call_tool(name, arguments, **options)
    rpc("tools/call", { name: name, arguments: arguments }, **options).fetch("result")
  end

  def result_of(name, arguments, **options)
    result = call_tool(name, arguments, **options)
    expect(result["isError"]).to be_falsey, result.inspect
    expect(JSON.parse(result.fetch("content").sole.fetch("text"))).to eq(result.fetch("structuredContent"))
    result.fetch("structuredContent")
  end

  it "advertises only Ascent permissions, the five typed tools and the working skill" do
    get "/.well-known/oauth-protected-resource/mcp"
    expect(response.parsed_body).to include("resource" => AscentMcp.resource,
      "authorization_servers" => [ "https://speaker.example/wires" ], "scopes_supported" => grant["scope"].split)
    expect(rpc("tools/list").dig("result", "tools").pluck("name")).to match_array(%w[find_candidacies find_approaches inspect_research submit_research get_research_status list_skills get_skill])
    uri = rpc("skills/list").dig("result", "skills").sole.fetch("uri")
    expect(rpc("resources/read", { uri: uri }).dig("result", "contents").sole.fetch("text")).to eq(skill)
    expect(result_of("list_skills", {}).fetch("skills").sole).to include("name" => "ascent-research", "uri" => uri)
    expect(result_of("get_skill", { name: "ascent-research" })).to include("name" => "ascent-research", "uri" => uri, "content" => skill)
    grant["scope"] = AscentMcp::WRITE
    expect(result_of("get_skill", { name: "ascent-research" }).fetch("content")).to eq(skill)
    expect(call_tool("get_skill", { name: "nonexistent" })["isError"]).to be(true)
  end

  it "rejects stale, foreign, disconnected, expired and revoked grants despite a browser login" do
    sign_in voter
    [ nil, "revoked" ].each do |token|
      rpc("tools/list", token: token)
      expect(response).to have_http_status(:unauthorized)
      expect(response.headers["WWW-Authenticate"]).to include(AscentMcp.resource_metadata_url)
    end
    { "aud" => "https://athleteace.test/mcp", "rizz_epoch" => 2, "exp" => 1.minute.ago.to_i, "sub" => "unbound" }.each do |key, value|
      original = grant[key]
      grant[key] = value
      rpc("tools/list")
      expect(response).to have_http_status(:unauthorized)
      grant[key] = original
    end
    binding.update!(status: "disconnected")
    rpc("tools/list")
    expect(response).to have_http_status(:unauthorized)
  end

  it "checks write access again on form resumption and only accepts the source title" do
    submission.fetch("source").delete("title")
    params = { name: "submit_research", arguments: submission }
    expect(rpc("tools/call", params).dig("result", "isError")).to be(true)
    expect(rpc("tools/call", params, modern: true).dig("result", "inputRequests", "source_title", "method")).to eq("elicitation/create")
    params[:inputResponses] = { source_title: { action: "decline" } }
    expect(rpc("tools/call", params, modern: true).dig("result", "isError")).to be(true)
    params[:inputResponses] = { source_title: { action: "accept", content: { title: "May town hall" } } }
    grant["scope"] = AscentMcp::READ
    rpc("tools/call", params, modern: true)
    expect(response).to have_http_status(:forbidden)
    expect(response.headers["WWW-Authenticate"]).to include(AscentMcp::WRITE)
    expect(WireResearchProposal.count).to eq(0)
    grant["scope"] = AscentMcp::WRITE
    rpc("tools/call", params, modern: true)
    expect(WireResearchProposal.sole.submission.dig("source", "title")).to eq("May town hall")
    rpc("tools/call", { name: "inspect_research", arguments: { candidacy_id: candidate.id } })
    expect(response).to have_http_status(:forbidden)
  end

  it "keeps rejected standalone publications out of profiles and returns no explanations to the Wire" do
    receipt = result_of("submit_research", submission.except("evidence"))
    sign_in moderator
    review(receipt, action: "reject")
    expect(response).to have_http_status(:ok)
    expect(result_of("get_research_status", receipt)).to eq("status" => "rejected")
    expect(Communication.count).to eq(0)
    expect(InEarMonitor::Outbox.find_by!(event: "catalog_submission_reviewed").details).to include("wire_id" => "dot", "status" => "rejected")
    get candidacy_path(candidate)
    expect(response.parsed_body.text).not_to include(submission.dig("source", "title"))
  end

  it "accepts a communication alone and later reuses it to clarify a stance" do
    stance = create(:stance, candidacy: candidate, approach: approach)
    sign_in moderator
    receipt = result_of("submit_research", submission.except("evidence"))
    review(receipt)
    expect(response).to have_http_status(:ok)
    get candidacy_path(candidate)
    expect(response.parsed_body.text).to include(submission.dig("source", "title"))
    submission["request_id"] = "town-hall-clarification"
    submission["evidence"].merge!("stance_id" => stance.id, "relation" => "clarifies")
    receipt = result_of("submit_research", submission)
    review(receipt)
    expect(response).to have_http_status(:ok), response.body
    expect(CommunicationFeature.sole.communication).to eq(Communication.sole)
    expect(stance.stance_evidences.sole.relation).to eq("clarifies")
    expect(call_tool("submit_research", submission.merge("request_id" => "retry-new-id"))["isError"]).to be(true)
  end

  it "prevents stale approval if the interpretation changed, with no partial publication" do
    stance = create(:stance, candidacy: candidate, approach: approach)
    submission["evidence"]["stance_id"] = stance.id
    receipt = result_of("submit_research", submission)
    stance.update!(explanation: "A different position")
    sign_in moderator
    review(receipt)
    expect(response).to have_http_status(:conflict)
    expect(Communication.count).to eq(0)
    expect(WireResearchProposal.sole.moderation_status).to eq("pending")
    expect(InEarMonitor::Outbox.where(event: "catalog_submission_reviewed")).to be_empty
  end

  it "keeps invalid attribution, voting fields and fabricated associations out of the queue" do
    unsupported = submission["evidence"].except("quote", "offset_seconds")
    changes = [
      { "source" => submission["source"].merge("url" => "javascript:hello") },
      { "source" => submission["source"].merge("published_on" => "2026-02-30") },
      { "source" => submission["source"].merge("channel_id" => SecureRandom.uuid) },
      { "evidence" => unsupported }, { "evidence" => unsupported.merge("quote" => "a" * 301) },
      { "evidence" => submission["evidence"].merge("relation" => "contradicts") },
      { "evidence" => submission["evidence"].merge("stance_id" => SecureRandom.uuid) },
      { "rating" => 499, "baseline" => 123 }
    ]
    changes.each do |change|
      result = rpc("tools/call", { name: "submit_research", arguments: submission.merge(change) })
      expect(result["error"] || result.dig("result", "isError")).to be_truthy, result.inspect
    end
    expect(WireResearchProposal.count).to eq(0)
  end

  def review(receipt, action: "approve", revision: 1)
    patch moderation_review_path(subject_type: "WireResearchProposal", id: receipt.fetch("proposal_id")),
      params: { review_action: action, revision: revision, status: "pending", reason: "Checked speaker and source" }, as: :json
  end

  it "fetches the ten best matching policies per approach in one query" do
    other = create(:approach, issue: approach.issue, title: "Reduce bridge traffic")
    [ approach, other ].each do |proposal|
      11.times { |n| create(:policy, approach: proposal, title: "Access %02d" % n) }
      create(:policy, approach: proposal, title: "West bridge")
    end

    reads = []
    collect = ->(*, payload) { reads << payload[:sql] if payload[:sql].include?('FROM "policies"') }
    result = ActiveSupport::Notifications.subscribed(collect, "sql.active_record") do
      result_of("find_approaches", { query: "bridge" })
    end
    expect(result["results"].pluck("approach_id")).to contain_exactly(approach.id, other.id)
    result["results"].each do |row|
      expect(row["policies"].pluck("title")).to eq([ "West bridge", *("Access 00".."Access 08") ])
    end
    expect(reads.size).to eq(2) # Search the titles, then load the page's ranked policies.
  end

  it "distinguishes elections and discovers a topic through its enacted policy" do
    other = create(:candidacy, citizen: candidate.citizen)
    create(:policy, title: "Crossing Charges Act", approach: approach, status: "enacted")
    matches = result_of("find_candidacies", { query: "Okafor", choose: true }).fetch("results")
    expect(matches.pluck("candidacy_id")).to contain_exactly(candidate.id, other.id)
    expect(matches.first.keys).to include("office", "election_date", "jurisdiction", "election_kind")
    expect(result_of("find_approaches", { query: "Transportation" })["results"].sole["approach_id"]).to eq(approach.id)
    expect(result_of("find_candidacies", { query: "Okafor", place: candidate.office.jurisdiction.name })["results"].pluck("candidacy_id")).to include(candidate.id)
    item = result_of("find_approaches", { query: "Crossing Charges" }).fetch("results").sole
    expect(item).to include("topic" => "Transportation", "issue" => "Bridge funding", "approach_id" => approach.id)
    expect(item["policies"].sole["status"]).to eq("enacted")
    params = { name: "find_candidacies", arguments: { query: "Okafor", choose: true } }
    expect(rpc("tools/call", params, modern: true).dig("result", "resultType")).to eq("input_required")
    params[:inputResponses] = { candidate: { action: "accept", content: { candidacy_id: other.id } } }
    selected = rpc("tools/call", params, modern: true).dig("result", "structuredContent", "results")
    expect(selected.sole["candidacy_id"]).to eq(other.id)
  end

  it "reviews both skill examples and keeps conflicting evidence in chronological order" do
    ids = { candidacy_id: candidate.id, approach_id: approach.id }
    expect(result_of("inspect_research", ids)["stance"]).to be_nil
    receipt = result_of("submit_research", submission)
    expect(result_of("submit_research", submission.reverse_each.to_h)).to eq(receipt)
    expect(call_tool("submit_research", submission.except("evidence"))["isError"]).to be(true)
    expect(WireResearchProposal.sole).to have_attributes(wire_id: "dot", wire_grant_id: "grant/dot", voter: voter)
    expect(result_of("get_research_status", receipt)).to eq("status" => "pending")
    expect(call_tool("get_research_status", receipt, token: "muse-token")["isError"]).to be(true)
    expect([ Communication, Stance, StanceEvidence, CommunicationFeature ].map(&:count)).to eq([ 0, 0, 0, 0 ])
    get candidacy_path(candidate)
    expect(response.parsed_body.text).not_to include(submission.dig("source", "title"))
    sign_in voter
    review(receipt)
    expect(response).to have_http_status(:forbidden)
    sign_out voter
    sign_in moderator
    get moderation_queue_path
    expect(response.parsed_body.text).to include("Dana Okafor")
    get moderation_item_path(subject_type: "WireResearchProposal", id: receipt["proposal_id"])
    expect(response.parsed_body.text).to include("Dot", submission.dig("evidence", "quote"), submission.dig("evidence", "interpretation"))
    review(receipt, revision: 2)
    expect(response).to have_http_status(:conflict)
    review(receipt)
    expect(response).to have_http_status(:ok), response.body
    first = Stance.sole
    expect(result_of("get_research_status", receipt).dig("publication", "stance_id")).to eq(first.id)
    expect(MixingBoard::Decision.find_by!(subject: WireResearchProposal.sole).actor).to eq(moderator)
    second = examples.last
    second["evidence"]["stance_id"] = first.id
    followup = result_of("submit_research", second, token: "muse-token")
    expect(result_of("inspect_research", ids)["results"].size).to eq(1)
    review(followup)
    expect(response).to have_http_status(:ok), response.body
    sign_out moderator
    expect(first.reload.explanation).to eq(submission.dig("evidence", "interpretation"))
    expect(result_of("inspect_research", ids)["results"].pluck("relation")).to eq(%w[states contradicts])
    summary = result_of("inspect_research", { candidacy_id: candidate.id })
    expect(summary["results"].sole).to include("sources" => 2, "contradictions" => 1)
    get stance_path(first)
    expect(response.parsed_body.css("blockquote").map(&:text)).to eq(examples.map { |entry| entry.dig("evidence", "quote") })
    expect(response.parsed_body.text).to include("Sources conflict", "Contradicts", "1:42", "Archived copy", "Reviewed interpretation")
    expect(InEarMonitor::Outbox.where(event: "wire_proposal_submitted").count).to eq(2)
    expect(InEarMonitor::Outbox.where(event: "catalog_submission_reviewed").count).to eq(2)
  end
end
