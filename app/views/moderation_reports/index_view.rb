# frozen_string_literal: true

class Views::ModerationReports::IndexView < Views::ApplicationView
  prop :entries, Array

  def view_template
    div(class: "index-page moderation-reports-page") do
      PageHeader(
        title: "Reported content",
        eyebrow: "Moderation",
        lede: "Triage grouped user reports across ShoutOuts, Public Mountains, Mock Elections, and Profile Statements."
      )

      if @entries.any?
        ul(class: "list-rows") do
          @entries.each do |entry|
            record = entry.subject
            revision = record.respond_to?(:moderation_revision) ? record.moderation_revision : 1
            label = MixingBoard::ActorIdentity.label_for(record, adapter: AscentModerationAuthorizer)

            li(class: "list-row") do
              div(class: "list-row-main") do
                span(class: "list-row-title") { "#{entry.subject_type}: #{label}" }
                span(class: "list-row-meta") { "#{entry.open_count} open report(s) (#{entry.reasons.join(', ')})" }
              end
              if record.respond_to?(:moderation_status)
                div(class: "list-row-badges") do
                  button_to "Keep live", moderation_report_resolution_path(subject_type: entry.subject_type, id: entry.subject_id),
                    method: :patch,
                    params: { report_action: "keep", revision: revision, last_report_id: entry.latest_report_id, internal_reason: "Reviewed and kept live" },
                    class: "secondary"
                  button_to "Hide", moderation_report_resolution_path(subject_type: entry.subject_type, id: entry.subject_id),
                    method: :patch,
                    params: { report_action: "hide", revision: revision, last_report_id: entry.latest_report_id, internal_reason: "Hidden after report review" },
                    class: "secondary"
                end
              end
            end
          end
        end
      else
        section(class: "index-empty") do
          h2(class: "card-title") { "No open reports" }
          p(class: "card-text") { "All reported items have been triaged." }
        end
      end
    end
  end
end
