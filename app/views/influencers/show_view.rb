class Views::Influencers::ShowView < Views::ApplicationView
  prop :influencer, Voter
  prop :connected, _Boolean

  def view_template
    div(class: "index-page") do
      PageHeader(title: @influencer.full_name, eyebrow: "Influencer", trail: [ [ "Invites leaderboard", invites_path ] ],
        lede: pluralize(@influencer.invites.count, "connected voter"), lede_id: "influencer-count", record: @influencer)
      profile_links
      statements
      connection
    end
  end

  private

  def profile_links
    disclosure("Links", @influencer.voter_links.visible.to_a) do |link|
      link_to link.label, link.url, target: "_blank", rel: "nofollow noopener noreferrer", class: "link"
      report_button link, "Report link: #{link.label}"
    end
  end

  def statements
    disclosure("Statements", @influencer.voter_statements.visible.to_a) do |statement, number|
      p(class: "whitespace-pre-wrap") { statement.body }
      report_button statement, "Report statement #{number}"
    end
  end

  def disclosure(heading, items)
    details(class: "place-section influencer-disclosure", id: "influencer-#{heading.downcase}") do
      summary(class: "card-title") { "#{heading} (#{items.size})" }
      if items.any?
        ol(class: "influencer-content-list") do
          items.each.with_index(1) do |item, number|
            li(class: "influencer-content-entry") { yield item, number }
          end
        end
      else
        p { "No #{heading.downcase} yet." }
      end
    end
  end

  def connection
    section(class: "place-section") do
      p(id: "connection-message", role: "status") { "Connect to this influencer. You can stay connected to other influencers too." }
      div(id: "influencer-connection") do
        InfluencerConnection(influencer: @influencer, connected: @connected, source: "influencer")
      end
    end
  end

  # Readers report what an influencer wrote; the influencer and signed-out visitors see no button.
  def report_button(item, aria_label)
    return if current_voter.nil? || current_voter == @influencer

    render partial("mixing_board/moderation/report_button", subject: item, url: moderation_reports_path,
      aria_label:, submit_class: "secondary", reported: view_context.mixing_board_reported_by?(item, current_voter))
  end
end
