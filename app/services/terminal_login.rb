# frozen_string_literal: true

# The terminal is its own public Rizz client. Only the encrypted Terminalwire
# session has the PKCE verifier. The browser hands back a short-lived code.
class TerminalLogin
  class Error < StandardError; end

  def self.issuer = "#{RizzSignIn.configuration.issuer}/wires"
  def self.client_id = "#{AscentMcp.resource}/terminal/client.json"
  def self.callback = "#{AscentMcp.resource}/terminal/callback"

  def self.metadata
    { client_id: client_id, client_name: "Ascent Terminal", redirect_uris: [ callback ],
      grant_types: [ "authorization_code" ], response_types: [ "code" ],
      token_endpoint_auth_method: "none", scope: AscentMcp::READ }
  end

  def self.receive(state:, iss:, code:, error:)
    return unless iss == issuer && state.is_a?(String)
    return unless error == "access_denied" || (error.nil? && code.is_a?(String) && code.match?(/\A[A-Za-z0-9_-]{43}\z/))

    nonce = verifier.verified(state, purpose: :terminal)
    return unless nonce

    result = error ? "denied" : code
    return unless Rails.cache.write(cache_key(nonce), result, expires_in: 5.minutes, unless_exist: true)
    error ? :denied : :approved
  end

  def self.verifier = Rails.application.message_verifier(:terminal_login)
  def self.cache_key(nonce) = "terminal-login/#{nonce}"

  def initialize(session)
    @session = session
  end

  def start
    raise Error, "Rizz is unavailable on this server." unless RizzSignIn.configuration.configured?
    raise Error, "Run ascent-terminal logout before starting a new connection." if @session["token"]

    nonce = SecureRandom.urlsafe_base64(32)
    verifier = SecureRandom.urlsafe_base64(48)
    state = self.class.verifier.generate(nonce, purpose: :terminal, expires_in: 10.minutes)
    @session.write("nonce" => nonce, "verifier" => verifier)
    query = URI.encode_www_form(client_id: self.class.client_id, redirect_uri: self.class.callback,
      resource: AscentMcp.resource, scope: AscentMcp::READ, response_type: "code",
      state: state, code_challenge: RizzSignIn::Client.code_challenge(verifier), code_challenge_method: "S256")
    "#{self.class.issuer}/oauth/authorize?#{query}"
  end

  def identity
    saved = @session.read
    token = saved["token"] || exchange(saved)
    actor = RizzWireClient.authenticate(token)
    unless actor&.scopes == [ AscentMcp::READ ]
      raise Error, "Check the connection in Rizz or run ascent-terminal logout and ascent-terminal login."
    end
    actor
  end

  def logout
    saved = @session.read
    Rails.cache.delete(self.class.cache_key(saved["nonce"])) if saved["nonce"]
    return unless saved["token"]

    uri = URI("#{self.class.issuer}/oauth/revoke")
    request = Net::HTTP::Post.new(uri)
    request.set_form_data(client_id: self.class.client_id, token: saved["token"])
    # Rizz returns an empty 200 for revocation, unlike the JSON token endpoint.
    response = Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https",
      open_timeout: 3, read_timeout: 5, write_timeout: 5) { |http| http.request(request) }
    raise RizzSignIn::Unavailable unless response.is_a?(Net::HTTPSuccess)
  rescue RizzSignIn::Unavailable, SocketError, SystemCallError, Timeout::Error, IOError, Net::HTTPBadResponse, OpenSSL::SSL::SSLError
    raise Error, "Could not confirm revocation. Revoke the terminal connection in Rizz."
  ensure
    @session.reset
  end

  private

  def exchange(saved)
    raise Error, "Run ascent-terminal login to connect this terminal." unless saved["nonce"]
    key = self.class.cache_key(saved.fetch("nonce"))
    code = Rails.cache.read(key)
    raise Error, "Approve in your browser first. If the request expired, run ascent-terminal login again." unless code
    raise Error, "Connection declined. Run ascent-terminal login to start again." if code == "denied"

    uri = URI("#{self.class.issuer}/oauth/token")
    request = Net::HTTP::Post.new(uri)
    request.set_form_data(grant_type: "authorization_code", client_id: self.class.client_id, redirect_uri: self.class.callback,
      resource: AscentMcp.resource, code: code, code_verifier: saved.fetch("verifier"))
    result = RizzSignIn::HttpClient.request(request, uri)
    Rails.cache.delete(key)
    unless result["scope"] == AscentMcp::READ && result["token_type"] == "Bearer" && result["access_token"].present?
      raise Error, "Rizz did not grant read-only evidence access. Run ascent-terminal login again."
    end

    @session.write("token" => result.fetch("access_token"))
    result.fetch("access_token")
  rescue RizzSignIn::InvalidToken
    raise Error, "Rizz rejected the connection. Run ascent-terminal login again."
  end
end
