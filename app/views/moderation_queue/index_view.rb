# frozen_string_literal: true

class Views::ModerationQueue::IndexView < Views::ApplicationView
  prop :items, Array

  def view_template
    div(class: "index-page moderation-queue-page") do
      PageHeader(
        title: "Moderation queue",
        eyebrow: "Moderation",
        lede: "Review pending community submissions across ShoutOuts and registered Ascent content."
      )
      ModerationList(items: @items, empty_title: "Queue clear",
        empty_text: "No pending submissions need review right now.") { |record| submission(record) }
    end
  end

  private

  def submission(record)
    revision = MixingBoard::ActorIdentity.revision_of(record)
    status = MixingBoard::ActorIdentity.status_of(record)
    label = MixingBoard::ActorIdentity.label_for(record, adapter: AscentModerationAuthorizer)
    ModerationRow(record: record, title: "#{record.class.name}: #{label}",
      description: record.try(:message) || record.try(:description) || "Revision #{revision}",
      path: moderation_review_path(subject_type: record.class.name, id: record.id)) do |row|
      row.action("Approve", review_action: "approve", revision:, status:)
      row.action "Reject", review_action: "reject", revision:, status:, internal_reason: "Declined in review queue"
    end
  end
end
