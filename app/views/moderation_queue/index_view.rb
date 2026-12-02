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

      if @items.any?
        ul(class: "list-rows") do
          @items.each do |record|
            revision = MixingBoard::ActorIdentity.revision_of(record)
            status = MixingBoard::ActorIdentity.status_of(record)
            label = MixingBoard::ActorIdentity.label_for(record, adapter: AscentModerationAuthorizer)

            li(class: "list-row", id: dom_id(record)) do
              div(class: "list-row-main") do
                span(class: "list-row-title") { "#{record.class.name}: #{label}" }
                span(class: "list-row-meta") { record.try(:message) || record.try(:description) || "Revision #{revision}" }
              end
              div(class: "list-row-badges") do
                button_to "Approve", moderation_review_path(subject_type: record.class.name, id: record.id),
                  method: :patch,
                  params: { review_action: "approve", revision: revision, status: status },
                  class: "secondary"
                button_to "Reject", moderation_review_path(subject_type: record.class.name, id: record.id),
                  method: :patch,
                  params: { review_action: "reject", revision: revision, status: status, internal_reason: "Declined in review queue" },
                  class: "secondary"
              end
            end
          end
        end
      else
        section(class: "index-empty") do
          h2(class: "card-title") { "Queue clear" }
          p(class: "card-text") { "No pending submissions need review right now." }
        end
      end
    end
  end
end
