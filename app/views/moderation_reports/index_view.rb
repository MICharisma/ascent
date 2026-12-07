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
        ul(class: "list-rows") { @entries.each { report_row(it) } }
      else
        section(class: "index-empty") do
          h2(class: "card-title") { "No open reports" }
          p(class: "card-text") { "All reported items have been triaged." }
        end
      end
    end
  end

  private

  def report_row(entry)
    display = view_context.mixing_board_display_for(entry.subject)

    li(class: "list-row report-row") do
      div(class: "list-row-main") do
        span(class: "row-badge") { display[:type_label] }
        span(class: "list-row-title") { display[:title] }
        span(class: "list-row-meta") { display[:subtitle] } if display[:subtitle]
        blockquote(class: "report-content") { display[:content] } if display[:content]
        report_fields(display[:fields])
        span(class: "list-row-meta") { "#{pluralize(entry.open_count, 'open report')} (#{entry.reasons.join(', ')})" }
      end
      resolution_buttons(entry) if view_context.mixing_board_status_for(entry.subject) == "approved"
    end
  end

  def report_fields(fields)
    return if fields.empty?

    dl(class: "report-fields") do
      fields.each do |name, value|
        dt { name }
        dd { value.to_s }
      end
    end
  end

  def resolution_buttons(entry)
    params = { revision: view_context.mixing_board_revision_for(entry.subject), last_report_id: entry.latest_report_id }
    path = moderation_report_resolution_path(subject_type: entry.subject_type, id: entry.subject_id)

    div(class: "list-row-badges") do
      button_to "Keep live", path, method: :patch, class: "secondary",
        params: params.merge(report_action: "keep", internal_reason: "Reviewed and kept live")
      button_to "Hide", path, method: :patch, class: "secondary",
        params: params.merge(report_action: "hide", internal_reason: "Hidden after report review")
    end
  end
end
