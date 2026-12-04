# frozen_string_literal: true

class ModerationQueueController < ApplicationController
  skip_before_action :authorize_action_policy_resource!

  helper_method :queue_context, :can_resolve_escalations?

  def index
    authorize! :moderation, to: :index?, with: ModerationPolicy
    @selected_type = params[:item_type].presence
    @counts = MixingBoard::Queue.counts(actor: current_voter)
    @items = MixingBoard::Queue.call(actor: current_voter, types: @selected_type)
  end

  def show
    authorize! :moderation, to: :review?, with: ModerationPolicy
    @selected_type = params[:item_type].presence
    @item = resolve_subject!
    queue_items = MixingBoard::Queue.call(actor: current_voter, types: @selected_type)
    @previous_item, @next_item = MixingBoard::Queue.neighbors(queue_items, @item)
    @decisions = MixingBoard::Decision.where(subject: @item).order(created_at: :desc).limit(20)
    @escalation = MixingBoard::Escalation.open.find_by(subject: @item)
    owner = MixingBoard::ActorIdentity.owner_of(@item)
    @can_decide = @escalation.nil? && !MixingBoard::ActorIdentity.same?(owner, current_voter)
  end

  def update
    authorize! :moderation, to: :review?, with: ModerationPolicy
    @selected_type = params[:item_type].presence
    subject = resolve_subject!
    action = params[:decision].presence || params.require(:review_action)
    reason = params[:reason].presence || params[:internal_reason].presence

    next_item = nil
    if params[:return_to] == "next"
      queue_items = MixingBoard::Queue.call(actor: current_voter, types: @selected_type)
      _, next_item = MixingBoard::Queue.neighbors(queue_items, subject)
    end

    decision = record_decision!(subject: subject, action: action, reason: reason)
    remaining_items = MixingBoard::Queue.call(actor: current_voter, types: @selected_type)
    next_item ||= remaining_items.first if params[:return_to] == "next"

    respond_to do |format|
      if params[:return_to] == "queue"
        format.turbo_stream do
          streams = [
            turbo_stream.remove(helpers.mixing_board_row_dom_id(subject)),
            turbo_stream.update("moderation-queue-summary", "#{helpers.pluralize(remaining_items.size, 'submission')} · pending")
          ]
          if remaining_items.empty?
            streams << turbo_stream.update(
              "moderation-queue-list",
              '<div class="mb-panel"><h2>Nothing waiting here.</h2><p class="mb-caption">Submissions appear here when they need your attention.</p></div>'.html_safe
            )
          end
          render turbo_stream: streams
        end
      end
      format.html do
        if params[:return_to] == "next"
          if next_item
            redirect_to moderation_item_path(subject_type: next_item.class.name, id: next_item.id, **queue_context),
              notice: "Approved. Showing next submission.", status: :see_other
          else
            redirect_to moderation_queue_path(**queue_context), notice: "Approved. Queue is clear.", status: :see_other
          end
        else
          redirect_to moderation_queue_path(**queue_context),
            notice: "Decision recorded (#{decision.to_status}).", status: :see_other
        end
      end
      format.json { render json: { decision_id: decision.id, status: decision.to_status, disposition: decision.disposition }, status: :ok }
    end
  rescue MixingBoard::Conflict => error
    render_error(error.message, status: :conflict, fallback: error_fallback_path(subject))
  rescue MixingBoard::Unauthorized => error
    render_error(error.message, status: :forbidden, fallback: error_fallback_path(subject))
  rescue MixingBoard::UnknownSubject, ArgumentError => error
    render_error(error.message, status: :unprocessable_content, fallback: error_fallback_path(subject))
  end

  def escalate
    authorize! :moderation, to: :escalate?, with: ModerationPolicy
    @selected_type = params[:item_type].presence
    subject = resolve_subject!
    queue_items = MixingBoard::Queue.call(actor: current_voter, types: @selected_type)
    _, next_item = MixingBoard::Queue.neighbors(queue_items, subject)

    escalation = MixingBoard::Escalate.call(
      subject: subject,
      actor: current_voter,
      reason: params.require(:reason),
      request_key: params[:request_key].presence || SecureRandom.uuid_v7,
      revision: params.fetch(:revision, 1).to_i,
      status: params.fetch(:status, MixingBoard::ActorIdentity.status_of(subject)).to_s,
      subject_label: MixingBoard::Display.for(subject)[:title]
    )

    next_item ||= MixingBoard::Queue.call(actor: current_voter, types: @selected_type).first

    respond_to do |format|
      format.html do
        if next_item
          redirect_to moderation_item_path(subject_type: next_item.class.name, id: next_item.id, **queue_context),
            notice: "Escalated to administrators.", status: :see_other
        else
          redirect_to moderation_queue_path(**queue_context), notice: "Escalated to administrators.", status: :see_other
        end
      end
      format.json { render json: { escalation_id: escalation.id }, status: :created }
    end
  rescue MixingBoard::Conflict => error
    render_error(error.message, status: :conflict, fallback: error_fallback_path(subject))
  rescue MixingBoard::Unauthorized => error
    render_error(error.message, status: :forbidden, fallback: error_fallback_path(subject))
  rescue MixingBoard::UnknownSubject, ArgumentError => error
    render_error(error.message, status: :unprocessable_content, fallback: error_fallback_path(subject))
  end

  private

  def resolve_subject!
    klass = MixingBoard.subject_class(params[:subject_type])
    klass.find(params[:id])
  end

  def queue_context
    { item_type: @selected_type }.compact
  end

  def can_resolve_escalations?
    allowed_to?(:resolve_escalation?, :moderation, with: ModerationPolicy)
  end

  def error_fallback_path(subject)
    if subject && (params[:return_to] == "next" || request.referer&.include?("/moderation/"))
      return moderation_item_path(subject_type: subject.class.name, id: subject.id, **queue_context)
    end

    moderation_queue_path(**queue_context)
  rescue ActionController::UrlGenerationError
    moderation_queue_path(**queue_context)
  end

  def record_decision!(subject:, action:, reason:)
    if subject.is_a?(Channel)
      case action.to_s
      when "approve" then subject.approve!(current_voter)
      when "reject"
        raise ArgumentError, "Give a reason for this decision." if reason.blank?
        subject.reject!(current_voter)
      else
        raise ArgumentError, "Unknown review action for Channel"
      end
      MixingBoard::Decision.where(subject: subject).order(created_at: :desc).first
    elsif subject.is_a?(TierLists::List) || subject.is_a?(TierLists::ListedItem)
      action_str = action.to_s
      raise ArgumentError, "Unknown review action for #{subject.class.name}" unless %w[approve reject].include?(action_str)
      raise ArgumentError, "Give a reason when rejecting content." if action_str == "reject" && reason.blank?

      MixingBoard::Decision.transaction do
        subject.lock!
        owner = MixingBoard::ActorIdentity.owner_of(subject)
        raise MixingBoard::Unauthorized, "Moderators cannot review their own submissions." if MixingBoard::ActorIdentity.same?(owner, current_voter)

        subject.apply_moderation_action!(action_str)
        to_status = action_str == "approve" ? "approved" : "rejected"
        recorded = MixingBoard::Decision.create!(
          subject: subject,
          actor: current_voter,
          actor_kind: "human",
          decision_mode: "human",
          action: action_str,
          from_status: "pending",
          to_status: to_status,
          revision: 1,
          disposition: action_str == "approve" ? "clean_approve" : "reject_policy",
          severity: action_str == "reject" ? "medium" : "none",
          internal_reason: reason.presence || "Moderation decision",
          snapshot: MixingBoard::ActorIdentity.snapshot_of(subject),
          created_at: Time.current
        )
        MixingBoard::Signals.emit_for_decision!(decision: recorded, subject: subject, owner: owner)
        recorded
      end
    else
      MixingBoard::Review.call(
        record: subject,
        actor: current_voter,
        action: action,
        revision: params.require(:revision).to_i,
        status: params.require(:status),
        disposition: params[:disposition].presence,
        severity: params[:severity].presence,
        internal_reason: reason,
        author_feedback: params[:author_feedback].presence,
        request_key: params[:request_key].presence
      )
    end
  end

  def render_error(message, status:, fallback:)
    respond_to do |format|
      format.html { redirect_to fallback, alert: message, status: :see_other }
      format.json { render json: { error: message }, status: status }
    end
  end
end
