# frozen_string_literal: true

class TerminalSessionsController < ActionController::API
  def client
    render json: TerminalLogin.metadata
  end

  def callback
    response.headers["Cache-Control"] = "no-store"
    response.headers["Referrer-Policy"] = "no-referrer"
    case TerminalLogin.receive(state: params[:state], iss: params[:iss], code: params[:code], error: params[:error])
    when :approved
      render plain: "Return to your terminal and run ascent-terminal whoami within five minutes to finish connecting."
    when :denied
      render plain: "Connection declined. You can close this window."
    else
      render plain: "Invalid or expired connection. Run ascent-terminal login to start again.", status: :bad_request
    end
  end
end
