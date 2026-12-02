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

      if @escalations.any?
        ul(class: "list-rows") do
          @escalations.each do |esc|
            li(class: "list-row", id: dom_id(esc)) do
              div(class: "list-row-main") do
                span(class: "list-row-title") { "#{esc.subject_type}: #{esc.subject_label}" }
                span(class: "list-row-meta") { esc.reason }
              end
              div(class: "list-row-badges") do
                button_to "Approve", moderation_escalation_path(esc),
                  method: :patch,
                  params: { resolution: "approve", lock_version: esc.lock_version, internal_reason: "Approved on admin escalation review" },
                  class: "secondary"
                button_to "No change", moderation_escalation_path(esc),
                  method: :patch,
                  params: { resolution: "no_change", lock_version: esc.lock_version, internal_reason: "Closed without status change" },
                  class: "secondary"
              end
            end
          end
        end
      else
        section(class: "index-empty") do
          h2(class: "card-title") { "No open escalations" }
          p(class: "card-text") { "No escalated cases are waiting for an admin." }
        end
      end
    end
  end
end
