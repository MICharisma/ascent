class Views::Components::DeviseLinks < Views::ApplicationView
  def initialize
  end

  def view_template
    div(class: "devise-links") do
      if current_voter
        authenticated_links
      else
        unauthenticated_links
      end
    end
  end

  private

  def authenticated_links
    span(class: "voter-greeting") { "Hello, #{current_voter.first_name}" }
    link_to "Saved", engagements_path, class: "nav-auth-link saved-link"
    link_to "Profile", edit_voter_path(current_voter), class: "nav-auth-link"
    if StageDirection::Staging.enabled? && current_voter.admin?
      link_to "Coverage", "/admin/reports/coverage", class: "nav-auth-link"
      link_to "Behavior inventory", "/admin/reports/behaviors", class: "nav-auth-link"
    end
    moderation_menu
    link_to "Sign Out", destroy_voter_session_path,
            class: "nav-auth-link",
            data: { turbo_method: :delete }
  end

  def moderation_menu
    can_moderate = MixingBoard.configuration.authorize_adapter&.can_moderate?(current_voter, nil) || current_voter&.can_moderate?
    can_resolve_esc = MixingBoard.configuration.authorize_adapter&.can_resolve_escalation?(current_voter, nil) || current_voter&.admin?
    return unless current_voter&.can_review? || can_moderate

    div(class: "nav-group nav-group--end", data: { controller: "dropdown" }) do
      button(type: "button", class: "nav-auth-link nav-auth-dropdown-trigger",
        aria: { expanded: "false" },
        data: { action: "click->dropdown#toggle", dropdown_target: "trigger" }) do
        span { "Moderation" }
        span(class: "nav-group-arrow") { icon(:chevron_down) }
      end
      div(class: "nav-group-content", data: { dropdown_target: "menu" }) do
        moderation_link("Channel reviews", channels_path, :circle_check_big) if current_voter&.can_review?
        if can_moderate
          moderation_link("Review queue", moderation_queue_path, :shield_check)
          moderation_link("Reported content", moderation_reports_path, :flag)
        end
        moderation_link("Escalations", moderation_escalations_path, :shield_alert) if can_resolve_esc
      end
    end
  end

  def moderation_link(text, path, icon_name)
    link_to(path, class: (current_page?(path) ? "nav-link active" : "nav-link"), aria: { current: ("page" if current_page?(path)) }) do
      icon(icon_name)
      span { text }
    end
  end

  def unauthenticated_links
    link_to "Sign In", new_voter_session_path, class: "nav-auth-link sign-in-link"
    if Voter.google_sign_in_available?
      google_sign_in_button
    else
      link_to "Sign Up", new_voter_registration_path, class: "nav-auth-link sign-up-link"
    end
  end

  def google_sign_in_button
    origin = request.fullpath if respond_to?(:request, true) && request&.get?
    button_to voter_google_oauth2_omniauth_authorize_path(origin: origin), method: :post,
      class: "google-sign-in",
      aria: { label: "Get In with Google to Ascent" },
      form: { class: "google-sign-in-form", data: { turbo: false, turbo_frame: "_top" } } do
      img(src: "/google-g.png", width: 18, height: 18, alt: "")
      span(class: "google-sign-in-label") { "Get In" }
      img(src: "/icon.svg", width: 20, height: 20, alt: "", class: "google-sign-in-site")
    end
  end
end
