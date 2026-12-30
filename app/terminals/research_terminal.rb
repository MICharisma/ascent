# frozen_string_literal: true

class ResearchTerminal < Thor
  include Terminalwire::V2::Server::Thor

  def self.basename = "ascent-terminal"

  # Terminalwire dispatches outside the request thread. Give each command its
  # own Rails execution context, including connection and Current cleanup.
  def self.terminalwire(...)
    Rails.application.executor.wrap { super }
  rescue TerminalLogin::Error => error
    raise Thor::Error, error.message
  rescue RizzSignIn::Unavailable, RizzWireClient::ServiceUnavailable
    raise Thor::Error, "Rizz is unavailable. Try again later."
  end

  desc "login", "Open Rizz to approve a read-only Ascent Wire"
  def login
    browser.launch connection.start
    puts "Choose a Wire in Rizz, approve read-only evidence access, then run ascent-terminal whoami."
  end

  desc "whoami", "Check the Wire and the Ascent server"
  def whoami
    actor = connection.identity
    puts JSON.generate(resource: AscentMcp.resource, wire: actor.wire_label, scope: AscentMcp::READ)
  end

  desc "logout", "Revoke this terminal connection and remove its session"
  def logout
    connection.logout
    puts "Signed out of this terminal."
  end

  desc "catalog", "Count public Ascent research records"
  def catalog
    connection.identity
    campaigns = AscentMcp::Catalog.campaigns
    puts JSON.generate(
      resource: AscentMcp.resource,
      candidacies: campaigns.count,
      approaches: Approach.count,
      stances: Stance.where(candidacy: campaigns).count,
      communications: Communication.count
    )
  end

  desc "candidacies QUERY", "Search public candidacies by candidate name"
  option :place, type: :string, desc: "Optional place or jurisdiction name"
  option :offset, type: :numeric, default: 0, desc: "Pagination offset"
  def candidacies(query)
    connection.identity
    term = query.to_s.strip
    raise Thor::Error, "Supply a candidate name." if term.empty?

    offset = options[:offset].to_i.clamp(0, 1_000_000)
    puts JSON.generate(AscentMcp::Catalog.find_candidacies(query: term, place: options[:place], offset: offset))
  end

  desc "approaches QUERY", "Search topics, issues, approaches, and policies"
  option :offset, type: :numeric, default: 0, desc: "Pagination offset"
  def approaches(query)
    connection.identity
    term = query.to_s.strip
    raise Thor::Error, "Supply a search term." if term.empty?

    offset = options[:offset].to_i.clamp(0, 1_000_000)
    puts JSON.generate(AscentMcp::Catalog.find_approaches(query: term, offset: offset))
  end

  desc "inspect CANDIDACY_ID", "Read stances and recent sources for a candidacy"
  option :approach, type: :string, desc: "Optional approach ID for stance evidence"
  option :offset, type: :numeric, default: 0, desc: "Pagination offset"
  def inspect(candidacy_id)
    connection.identity
    offset = options[:offset].to_i.clamp(0, 1_000_000)
    puts JSON.generate(AscentMcp::Catalog.inspect_research(
      candidacy_id: candidacy_id, approach_id: options[:approach], offset: offset
    ))
  rescue ActiveRecord::RecordNotFound
    raise Thor::Error, "Check the candidacy or approach ID."
  end

  desc "status PROPOSAL_ID", "Check the review outcome for a proposal from this Wire"
  def status(proposal_id)
    actor = connection.identity
    proposal = WireResearchProposal.owned_by(actor).find(proposal_id)
    puts JSON.generate({ status: proposal.moderation_status, publication: proposal.publication }.compact)
  rescue ActiveRecord::RecordNotFound
    raise Thor::Error, "Use a proposal ID submitted by this Wire."
  end

  private

  def connection
    raise Thor::Error, "Allow Terminalwire session storage for this server." unless context.storage_path
    TerminalLogin.new(session)
  end
end
