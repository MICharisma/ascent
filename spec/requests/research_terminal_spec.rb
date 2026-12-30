# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Ascent research terminal", type: :request do
  V2 = Terminalwire::V2
  let(:files) { {} }
  let(:config) do
    RizzSignIn::Configuration.new(env: { "RIZZ_OIDC_ISSUER" => "https://speaker.example",
      "RIZZ_OIDC_CLIENT_ID" => "ascent:test", "RIZZ_OIDC_CLIENT_SECRET" => "test" })
  end
  let(:voter) { create(:voter) }
  let(:token) { SecureRandom.urlsafe_base64(32) }
  let(:code) { SecureRandom.urlsafe_base64(32) }
  let(:grant) do
    { "active" => true, "sub" => "linked", "aud" => AscentMcp.resource, "exp" => 1.day.from_now.to_i,
      "wire_id" => "dot", "wire_label" => "Dot", "grant_id" => "terminal", "rizz_epoch" => 2,
      "scope" => AscentMcp::READ }
  end

  before do
    VoterRizzBinding.create!(voter: voter, rizz_sub: "linked", operation_id: SecureRandom.uuid, rizz_session_epoch: 2)
    allow(Rails).to receive(:cache).and_return(ActiveSupport::Cache::MemoryStore.new)
    allow(RizzSignIn).to receive(:configuration).and_return(config)
    allow(RizzWireClient).to receive(:introspect).with(token).and_return(grant)
    allow(Net::HTTP).to receive(:start).with("speaker.example", 443, hash_including(use_ssl: true)) do |&block|
      http = instance_double(Net::HTTP)
      allow(http).to receive(:request) do |request|
        fields = URI.decode_www_form(request.body).to_h
        expect(fields["client_id"]).to eq("https://ascent.test/mcp/terminal/client.json")
        expect(request["Authorization"]).to be_nil
        case request.path
        when "/wires/oauth/token"
          expect(fields).to include("code" => code, "resource" => AscentMcp.resource,
            "redirect_uri" => "https://ascent.test/mcp/terminal/callback", "grant_type" => "authorization_code")
          expect(RizzSignIn::Client.code_challenge(fields.fetch("code_verifier"))).to eq(@login.fetch("code_challenge"))
          payload = { access_token: token, token_type: "Bearer", scope: AscentMcp::READ }
        when "/wires/oauth/revoke"
          expect(fields["token"]).to eq(token)
          @revoked = true
        else
          raise "Unexpected OAuth request"
        end
        Net::HTTPOK.new("1.1", "200", "OK").tap { |reply| allow(reply).to receive(:body).and_return(payload ? payload.to_json : "") }
      end
      block.call(http)
    end
  end

  def terminal(*args, status: 0)
    output = +"".b
    transport = V2::Transport::Queue.new(sink: lambda do |bytes|
      frame = V2::Codec.decode(bytes)
      case frame["t"]
      when V2::Protocol::Type::DATA
        output << frame.fetch("bytes")
      when V2::Protocol::Type::REQUEST
        value = workstation(frame)
        transport.deliver V2::Codec.encode(V2::Frames.response_ok(sid: frame.fetch("sid"), value: value))
      end
    end)
    hello = V2::Frames.hello(protocol: 2, capabilities: V2::Protocol::CAPABILITIES,
      terminal: V2::Frames::DEFAULT_TERMINAL.merge("stdin" => { "kind" => "tty" }),
      program: { "name" => "ascent", "args" => args }, entitlement: { "paths" => [ { "glob" => "/storage/**" } ] })
    transport.deliver V2::Codec.encode(hello)
    handler = V2::Server::Handler.new(cli_class: ResearchTerminal, verbose: true)
    expect(handler.call(transport: transport)).to eq(status), output
    output.force_encoding("UTF-8")
  end

  def workstation(frame)
    args = frame.fetch("params")
    path = args["path"]
    case frame.values_at("resource", "method")
    when %w[file exist] then files.key?(path)
    when %w[file read] then files.fetch(path)
    when %w[file write] then files[path] = args.fetch("content")
    when %w[file delete] then files.delete(path)
    when %w[directory create] then true
    when %w[browser launch]
      uri = URI(args.fetch("url"))
      expect(uri.origin + uri.path).to eq("https://speaker.example/wires/oauth/authorize")
      @login = URI.decode_www_form(uri.query).to_h
      expect(@login.fetch("state").bytesize).to be <= 256
      true
    else raise "Unexpected workstation request"
    end
  end

  def approve
    terminal "login"
    get "/mcp/terminal/callback", params: { state: @login.fetch("state"), iss: "https://speaker.example/wires", code: code }
    expect(response).to have_http_status(:ok)
  end

  it "names the launcher in help and browser instructions" do
    expect(terminal("help")).to include("ascent-terminal catalog", "ascent-terminal candidacies", "ascent-terminal inspect")
    approve
    expect(response.body).to include("ascent-terminal whoami")
  end

  it "advertises only the canonical read-only client and requires a WebSocket for commands" do
    get "/mcp/terminal/client.json"
    expect(response.parsed_body).to include("client_id" => "https://ascent.test/mcp/terminal/client.json",
      "redirect_uris" => [ "https://ascent.test/mcp/terminal/callback" ], "scope" => AscentMcp::READ,
      "grant_types" => [ "authorization_code" ], "token_endpoint_auth_method" => "none")
    get "/mcp/terminal"
    expect(response.status).to eq(426)
  end

  it "finishes browser approval only on the initiating terminal, then revokes its grant on logout" do
    expect(terminal("catalog", status: 1)).to include("ascent-terminal login")
    approve
    expect(@login).to include("client_id" => TerminalLogin.client_id, "scope" => AscentMcp::READ,
      "resource" => AscentMcp.resource, "code_challenge_method" => "S256")
    expect(response.headers["Cache-Control"]).to include("no-store")
    expect(response.body).not_to include(code)

    initiating_session = files.dup
    files.clear
    expect(terminal("whoami", status: 1)).to include("ascent-terminal login")
    files.replace(initiating_session)

    expect(JSON.parse(terminal("whoami"))).to include("wire" => "Dot", "scope" => AscentMcp::READ)
    expect(files.keys).to eq([ "/storage/session.jwt" ])
    expect(files.values.sole).not_to include(token)
    expect(JSON.parse(terminal("catalog"))).to include("resource" => AscentMcp.resource)

    terminal "logout"
    expect(@revoked).to be(true)
    expect(files).to be_empty
    expect(terminal("catalog", status: 1)).to include("ascent-terminal login")
  end

  it "keeps the pending code if Rizz is unavailable and clears the session even if revocation fails" do
    approve
    allow(RizzSignIn::HttpClient).to receive(:request).and_raise(RizzSignIn::Unavailable)
    expect(terminal("whoami", status: 1)).to include("Rizz is unavailable")
    allow(RizzSignIn::HttpClient).to receive(:request).and_call_original
    expect(JSON.parse(terminal("whoami"))).to include("wire" => "Dot")

    allow(Net::HTTP).to receive(:start).and_raise(SocketError)
    expect(terminal("logout", status: 1)).to include("Revoke the terminal connection in Rizz")
    expect(files).to be_empty
  end

  it "rejects an untrusted issuer, invalid state, repeated callback, denied connection, and expired login" do
    terminal "login"
    params = { state: @login.fetch("state"), iss: TerminalLogin.issuer, error: "access_denied" }
    [ { iss: "https://elsewhere.example" }, { state: "other" } ].each do |change|
      get "/mcp/terminal/callback", params: params.merge(change)
      expect(response).to have_http_status(:bad_request)
    end
    get "/mcp/terminal/callback", params: params
    expect(response.body).to include("declined")
    get "/mcp/terminal/callback", params: params.except(:error).merge(code: code)
    expect(response).to have_http_status(:bad_request)
    expect(terminal("whoami", status: 1)).to include("declined")

    terminal "logout"
    terminal "login"
    travel 11.minutes
    get "/mcp/terminal/callback", params: { state: @login.fetch("state"), iss: TerminalLogin.issuer, code: code }
    expect(response).to have_http_status(:bad_request)
  end

  it "searches candidacies and approaches, inspects research, checks own proposals, and enforces read-only scope" do
    candidacy = create(:candidacy, citizen: create(:citizen, first_name: "Dana", last_name: "Okafor", middle_name: nil))
    approach = create(:approach, title: "Repeal the bridge toll",
      issue: create(:issue, title: "Bridge funding", topic: create(:topic, title: "Transportation")))
    own_proposal = WireResearchProposal.create!(voter: voter, wire_id: "dot", wire_grant_id: "terminal",
      wire_label: "Dot", request_id: "req-1", submission: { "candidacy_id" => candidacy.id }, targets: { "name" => "Dana Okafor" })
    other_proposal = WireResearchProposal.create!(voter: voter, wire_id: "muse", wire_grant_id: "other",
      wire_label: "Muse", request_id: "req-2", submission: { "candidacy_id" => candidacy.id }, targets: { "name" => "Dana Okafor" })

    approve
    expect(JSON.parse(terminal("catalog"))).to include("candidacies" => 1, "approaches" => 1)
    expect(JSON.parse(terminal("candidacies", "Okafor")).fetch("results").sole).to include("candidacy_id" => candidacy.id)
    expect(JSON.parse(terminal("approaches", "bridge")).fetch("results").sole).to include("approach_id" => approach.id)
    expect(JSON.parse(terminal("inspect", candidacy.id, "--approach", approach.id))).to include("candidacy" => hash_including("candidacy_id" => candidacy.id))
    expect(JSON.parse(terminal("status", own_proposal.id))).to include("status" => own_proposal.moderation_status)
    expect(terminal("status", other_proposal.id, status: 1)).to include("submitted by this Wire")

    grant["scope"] = "#{AscentMcp::READ} #{AscentMcp::WRITE}"
    expect(terminal("catalog", status: 1)).to include("Check the connection")
    grant["scope"] = AscentMcp::READ
    grant["active"] = false
    expect(terminal("catalog", status: 1)).to include("Check the connection")
  end
end
