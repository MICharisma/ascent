# frozen_string_literal: true

class Views::ModerationEscalations::IndexView < Views::ApplicationView
  prop :escalations, ActiveRecord::Relation

  def view_template
    div(class: "index-page moderation-escalations-page") do
      PageHeader(
        title: "Escalations",
        eyebrow: "Moderation",
        lede: "Admin review for escalated moderation cases."
      )
      ModerationList(items: @escalations, empty_title: "No open escalations",
        empty_text: "No escalated cases are waiting for an admin.") { |escalation| review_case(escalation) }
    end
  end

  private

  def review_case(escalation)
    ModerationRow(record: escalation, title: "#{escalation.subject_type}: #{escalation.subject_label}",
      description: escalation.reason, path: moderation_escalation_path(escalation)) do |row|
      row.action "Approve", resolution: "approve", lock_version: escalation.lock_version,
        internal_reason: "Approved on admin escalation review"
      row.action "No change", resolution: "no_change", lock_version: escalation.lock_version,
        internal_reason: "Closed without status change"
    end
  end
end
