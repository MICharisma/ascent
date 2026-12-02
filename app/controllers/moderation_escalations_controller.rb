# frozen_string_literal: true

class ModerationEscalationsController < ApplicationController
  skip_before_action :authorize_action_policy_resource!

  def index
    authorize! :moderation, to: :resolve_escalation?, with: ModerationPolicy
    @escalations = MixingBoard::Escalation.open.order(:created_at, :id)
    render Views::ModerationEscalations::IndexView.new(escalations: @escalations)
  end

  def update
    authorize! :moderation, to: :resolve_escalation?, with: ModerationPolicy
    escalation = MixingBoard::Escalation.find(params[:id])
    MixingBoard::ResolveEscalation.call(
      escalation: escalation,
      actor: current_voter,
      resolution: params.require(:resolution),
      internal_reason: params.require(:internal_reason),
      lock_version: params.require(:lock_version).to_i,
      disposition: params[:disposition].presence,
      severity: params[:severity].presence
    )

    respond_to do |format|
      format.html { redirect_to moderation_escalations_path, notice: "Escalation resolved (#{escalation.reload.resolution}).", status: :see_other }
      format.json { render json: { escalation_id: escalation.id, resolution: escalation.reload.resolution }, status: :ok }
    end
  rescue MixingBoard::Conflict => error
    render_error(error.message, status: :conflict)
  rescue MixingBoard::Unauthorized => error
    render_error(error.message, status: :forbidden)
  rescue ArgumentError => error
    render_error(error.message, status: :unprocessable_content)
  end

  private

  def render_error(message, status:)
    respond_to do |format|
      format.html { redirect_to moderation_escalations_path, alert: message, status: :see_other }
      format.json { render json: { error: message }, status: status }
    end
  end
end
