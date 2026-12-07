class Views::Influencers::ShowView < Views::ApplicationView
  prop :influencer, Voter
  prop :connected, _Boolean

  def view_template
    div(class: "index-page") do
      PageHeader(title: @influencer.full_name, eyebrow: "Influencer", trail: [ [ "Invites leaderboard", invites_path ] ],
        lede: pluralize(@influencer.invites.count, "connected voter"), record: @influencer)
      links = @influencer.voter_links.visible.to_a
      details(class: "place-section influencer-disclosure", id: "influencer-links") do
        summary(class: "card-title") { "Links (#{links.size})" }
        if links.any?
          ol(class: "influencer-content-list") do
            links.each do |link|
              li(class: "influencer-content-entry") do
                link_to link.label, link.url, target: "_blank", rel: "nofollow noopener noreferrer", class: "link"
                report_button link, "Report link: #{link.label}"
              end
            end
          end
        else
          p { "No links yet." }
        end
      end
      statements = @influencer.voter_statements.visible.to_a
      details(class: "place-section influencer-disclosure", id: "influencer-statements") do
        summary(class: "card-title") { "Statements (#{statements.size})" }
        if statements.any?
          ol(class: "influencer-content-list") do
            statements.each.with_index(1) do |statement, number|
              li(class: "influencer-content-entry") do
                p(class: "whitespace-pre-wrap") { statement.body }
                report_button statement, "Report statement #{number}"
              end
            end
          end
        else
          p { "No statements yet." }
        end
      end
      section(class: "place-section") do
        p { "Connect to this influencer. You can stay connected to other influencers too." }
        InfluencerConnection(influencer: @influencer, connected: @connected, source: "influencer")
      end
    end
  end

  private

  # Readers report what an influencer wrote; the influencer and signed-out visitors see no button.
  def report_button(item, aria_label)
    return if current_voter.nil? || current_voter == @influencer

    render partial("mixing_board/moderation/report_button", subject: item, url: moderation_reports_path,
      aria_label:, submit_class: "secondary", reported: view_context.mixing_board_reported_by?(item, current_voter))
  end
end
