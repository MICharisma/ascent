# frozen_string_literal: true

class ModerationQueueController < ApplicationController
  skip_before_action :authorize_action_policy_resource!

  def index
    authorize! :moderation, to: :index?, with: ModerationPolicy
    @items = MixingBoard::Queue.call(actor: current_voter)
    render Views::ModerationQueue::IndexView.new(items: @items)
  end

  def update
    authorize! :moderation, to: :review?, with: ModerationPolicy
    subject = resolve_subject!
    decision = MixingBoard::Review.call(
      record: subject,
      actor: current_voter,
      action: params.require(:review_action),
      revision: params.require(:revision).to_i,
      status: params.require(:status),
      disposition: params[:disposition].presence,
      severity: params[:severity].presence,
      internal_reason: params[:internal_reason].presence,
      author_feedback: params[:author_feedback].presence,
      request_key: params[:request_key].presence
    )

    respond_to do |format|
      format.html { redirect_to moderation_queue_path, notice: "Decision recorded (#{decision.to_status}).", status: :see_other }
      format.json { render json: { decision_id: decision.id, status: decision.to_status, disposition: decision.disposition }, status: :ok }
    end
  rescue MixingBoard::Conflict => error
    render_error(error.message, status: :conflict, fallback: moderation_queue_path)
  rescue MixingBoard::Unauthorized => error
    render_error(error.message, status: :forbidden, fallback: moderation_queue_path)
  rescue MixingBoard::UnknownSubject, ArgumentError => error
    render_error(error.message, status: :unprocessable_content, fallback: moderation_queue_path)
  end

  def escalate
    authorize! :moderation, to: :escalate?, with: ModerationPolicy
    subject = resolve_subject!
    escalation = MixingBoard::Escalate.call(
      subject: subject,
      actor: current_voter,
      reason: params.require(:reason),
      request_key: params[:request_key].presence || SecureRandom.uuid_v7,
      revision: params.require(:revision).to_i,
      status: params.require(:status)
    )

    respond_to do |format|
      format.html { redirect_to moderation_queue_path, notice: "Escalated to administrators.", status: :see_other }
      format.json { render json: { escalation_id: escalation.id }, status: :created }
    end
  rescue MixingBoard::Conflict => error
    render_error(error.message, status: :conflict, fallback: moderation_queue_path)
  rescue MixingBoard::Unauthorized => error
    render_error(error.message, status: :forbidden, fallback: moderation_queue_path)
  rescue MixingBoard::UnknownSubject, ArgumentError => error
    render_error(error.message, status: :unprocessable_content, fallback: moderation_queue_path)
  end

  private

  def resolve_subject!
    klass = MixingBoard.subject_class(params[:subject_type])
    klass.find(params[:id])
  end

  def render_error(message, status:, fallback:)
    respond_to do |format|
      format.html { redirect_to fallback, alert: message, status: :see_other }
      format.json { render json: { error: message }, status: status }
    end
  end
end
