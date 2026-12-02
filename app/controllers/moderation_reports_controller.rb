# frozen_string_literal: true

class ModerationReportsController < ApplicationController
  skip_before_action :authorize_action_policy_resource!

  def index
    authorize! :moderation, to: :resolve_reports?, with: ModerationPolicy
    @entries = MixingBoard::ReportQueue.call(actor: current_voter)
    render Views::ModerationReports::IndexView.new(entries: @entries)
  end

  def create
    authorize! :moderation, to: :create_report?, with: ModerationPolicy
    reg = MixingBoard.subject_registration(params.require(:subject_type))
    raise MixingBoard::Unauthorized, "This content cannot be reported." unless reg.reportable

    subject = reg.subject_class.find(params.require(:subject_id))
    report = MixingBoard::Report.open.find_by(subject: subject, reporter: current_voter) ||
      MixingBoard::Report.create!(
        subject: subject,
        reporter: current_voter,
        reason: params.require(:reason),
        note: params[:note].presence
      )

    respond_to do |format|
      format.html { redirect_back fallback_location: root_path, notice: "Report received. A reviewer will look at it.", status: :see_other }
      format.json { render json: { report_id: report.id }, status: :created }
    end
  rescue MixingBoard::Unauthorized => error
    render_error(error.message, status: :forbidden)
  rescue MixingBoard::UnknownSubject, ActiveRecord::RecordInvalid, ArgumentError => error
    render_error(error.message, status: :unprocessable_content)
  end

  def update
    authorize! :moderation, to: :resolve_reports?, with: ModerationPolicy
    subject = MixingBoard.subject_class(params[:subject_type]).find(params[:id])
    decision = MixingBoard::ResolveReports.call(
      subject: subject,
      actor: current_voter,
      action: params.require(:report_action),
      revision: params.require(:revision).to_i,
      last_report_id: params.require(:last_report_id),
      disposition: params[:disposition].presence,
      severity: params[:severity].presence,
      internal_reason: params.require(:internal_reason)
    )

    respond_to do |format|
      format.html { redirect_to moderation_reports_path, notice: "Reports resolved (#{decision.action}).", status: :see_other }
      format.json { render json: { decision_id: decision.id, action: decision.action }, status: :ok }
    end
  rescue MixingBoard::Conflict => error
    render_error(error.message, status: :conflict)
  rescue MixingBoard::Unauthorized => error
    render_error(error.message, status: :forbidden)
  rescue MixingBoard::UnknownSubject, ArgumentError => error
    render_error(error.message, status: :unprocessable_content)
  end

  private

  def render_error(message, status:)
    respond_to do |format|
      format.html { redirect_to moderation_reports_path, alert: message, status: :see_other }
      format.json { render json: { error: message }, status: status }
    end
  end
end
