class Views::Components::InfluencerConnection < Views::ApplicationView
  prop :influencer, Voter
  prop :connected, _Boolean
  prop :source, String
  prop :page, _Nilable(Integer)

  def view_template
    return unless @influencer.public_influencer? && @influencer.publicly_visible_to?(current_voter)

    if @influencer == current_voter
      span(class: "row-badge") { "You" }
    elsif @connected
      span(class: "row-badge") { "Connected" }
    elsif current_voter
      params = { token: @influencer.invite_token, source: @source, page: @page }.compact
      form = { data: { turbo_frame: "invites-list", turbo_action: "replace" } } if @source == "leaderboard"
      button_to "Connect", invites_path, params: params, form: form, class: "secondary"
    else
      link_to "Sign in to connect", new_voter_session_path, class: "link"
    end
  end
end
