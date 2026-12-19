output_buffer << Phlex::HTML.render_in(self) do |html|
  html.nav(class: "auth-links", "aria-label": "Account help") do
    if controller_name != "sessions"
      html.p do
        html.plain "Already have an account? "
        concat link_to "Log in", new_session_path(resource_name)
      end
    end
    if devise_mapping.registerable? && controller_name != "registrations"
      html.p do
        html.plain "New to Ascent? "
        concat link_to "Sign up", new_registration_path(resource_name)
      end
    end
    if devise_mapping.confirmable? && controller_name != "confirmations"
      concat link_to "Didn't receive confirmation instructions?", new_confirmation_path(resource_name), class: "auth-help-link"
    end
  end
end
