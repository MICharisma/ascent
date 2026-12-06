# frozen_string_literal: true

class ModerationQueueController < ApplicationController
  skip_before_action :authorize_action_policy_resource!

  helper_method :queue_context, :can_resolve_escalations?

  def index
    authorize! :moderation, to: :index?, with: ModerationPolicy
    load_queue
  end

  def show
    authorize! :moderation, to: :review?, with: ModerationPolicy
    load_queue
    @item = resolve_subject!
    @position = @items.index(@item)
    @previous_item, @next_item = @queue.neighbors(@item)
    @decisions = MixingBoard::Decision.where(subject: @item).includes(:actor, supersedes_decision: :actor).order(created_at: :desc).limit(20)
    @escalation = MixingBoard::Escalation.open.find_by(subject: @item)
    owner = MixingBoard::ActorIdentity.owner_of(@item)
    @can_decide = @escalation.nil? && !MixingBoard::ActorIdentity.same?(owner, current_voter)
  end

  def update
    authorize! :moderation, to: :review?, with: ModerationPolicy
    load_queue
    subject = resolve_subject!
    action = params[:decision].presence || params.require(:review_action)
    reason = params[:reason].presence || params[:internal_reason].presence

    next_item = nil
    _, next_item = @queue.neighbors(subject) if params[:return_to] == "next"

    decision = record_decision!(subject: subject, action: action, reason: reason)
    load_queue
    next_item ||= @items.first if params[:return_to] == "next"

    respond_to do |format|
      if params[:return_to] == "queue"
        format.turbo_stream do
          streams = [
            turbo_stream.remove(helpers.mixing_board_row_dom_id(subject)),
            turbo_stream.update("moderation-queue-summary", "#{helpers.pluralize(@queue.total, 'submission')} · pending")
          ]
          if @queue.total.zero?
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
    load_queue
    subject = resolve_subject!
    _, next_item = @queue.neighbors(subject)

    escalation = MixingBoard::Escalate.call(
      subject: subject,
      actor: current_voter,
      reason: params.require(:reason),
      request_key: params[:request_key].presence || SecureRandom.uuid_v7,
      revision: params.fetch(:revision, 1).to_i,
      status: params.fetch(:status, MixingBoard::ActorIdentity.status_of(subject)).to_s,
      subject_label: MixingBoard::Display.for(subject)[:title]
    )

    load_queue
    next_item ||= @items.first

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

  def bulk
    authorize! :moderation, to: :review?, with: ModerationPolicy
    load_queue
    action = params[:decision].to_s
    result = MixingBoard::BulkReview.call(
      tokens: Array(params[:selected_items]),
      actor: current_voter,
      action: action,
      internal_reason: params[:reason],
      reviewer: method(:review_bulk_entry)
    )
    flash_key = result.applied.any? ? :notice : :alert
    redirect_to moderation_queue_path(**queue_context), status: :see_other, flash: { flash_key => bulk_result_message(action, result) }
  rescue MixingBoard::Unauthorized => error
    render_error(error.message, status: :forbidden, fallback: moderation_queue_path(**queue_context))
  rescue ArgumentError => error
    @bulk_reason = params[:reason]
    flash.now[:alert] = error.message
    render :index, status: :unprocessable_content
  end

  private

  def load_queue
    @selected_type = params[:item_type].presence
    @queue = MixingBoard::Queue.page(actor: current_voter, type: @selected_type, page: params[:page])
    @selected_type = @queue.type
    @counts = @queue.counts
    @items = @queue.items
  end

  def resolve_subject!
    klass = MixingBoard.subject_class(params[:subject_type])
    klass.find(params[:id])
  end

  def queue_context
    { item_type: @selected_type, page: (@queue && @queue.page > 1 ? @queue.page : nil) }.compact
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

  def review_bulk_entry(record:, entry:, actor:, action:, internal_reason:)
    record_decision!(
      subject: record,
      action: action,
      reason: internal_reason,
      expected_status: entry[:status],
      expected_revision: entry[:revision]
    )
  end

  def bulk_result_message(action, result)
    verb = action == "approve" ? "approved" : "rejected"
    applied_count = result.applied.size
    skipped_count = result.skipped.size
    if applied_count.positive? && skipped_count.positive?
      reasons = result.skipped.first(3).map { |entry| "#{entry[:label]}: #{entry[:error]}" }.join("; ")
      "#{helpers.pluralize(applied_count, 'submission')} #{verb}; #{skipped_count} skipped (#{reasons})."
    elsif applied_count.positive?
      "#{helpers.pluralize(applied_count, 'submission')} #{verb}."
    else
      reasons = result.skipped.first(3).map { |entry| "#{entry[:label]}: #{entry[:error]}" }.join("; ")
      "No submissions were #{verb} (#{reasons})."
    end
  end

  def record_decision!(subject:, action:, reason:, expected_status: nil, expected_revision: nil)
    if subject.is_a?(Channel)
      action_str = action.to_s
      raise ArgumentError, "Unknown review action for Channel" unless %w[approve reject].include?(action_str)
      raise ArgumentError, "Give a reason for this decision." if action_str == "reject" && reason.blank?

      MixingBoard::Decision.transaction do
        subject.lock!
        if MixingBoard::Escalation.open.exists?(subject: subject)
          raise MixingBoard::Unauthorized, "An admin must resolve the escalation before deciding this item."
        end
        if expected_status.present? && subject.review_status.to_s != expected_status.to_s
          raise MixingBoard::Conflict, "This submission changed. Reload before deciding."
        end

        if action_str == "approve"
          subject.approve!(current_voter, reason: reason)
        else
          subject.reject!(current_voter, reason: reason)
        end
        MixingBoard::Decision.where(subject: subject).order(created_at: :desc).first
      end
    elsif subject.is_a?(TierLists::List) || subject.is_a?(TierLists::ListedItem)
      action_str = action.to_s
      raise ArgumentError, "Unknown review action for #{subject.class.name}" unless %w[approve reject].include?(action_str)
      raise ArgumentError, "Give a reason when rejecting content." if action_str == "reject" && reason.blank?

      MixingBoard::Decision.transaction do
        subject.lock!
        if MixingBoard::Escalation.open.exists?(subject: subject)
          raise MixingBoard::Unauthorized, "An admin must resolve the escalation before deciding this item."
        end
        owner = MixingBoard::ActorIdentity.owner_of(subject)
        raise MixingBoard::Unauthorized, "Moderators cannot review their own submissions." if MixingBoard::ActorIdentity.same?(owner, current_voter)
        if expected_status.present? && MixingBoard::ActorIdentity.status_of(subject).to_s != expected_status.to_s
          raise MixingBoard::Conflict, "This submission changed. Reload before deciding."
        end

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
        revision: (expected_revision || params.require(:revision)).to_i,
        status: expected_status || params.require(:status),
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
