output_buffer << Phlex::HTML.render_in(self) do |html|
  if Voter.google_sign_in_available?
    content_for :head do
      html.link(rel: "stylesheet", href: "https://fonts.googleapis.com/css2?family=Google+Sans:wght@500&display=swap")
    end
    concat(button_to voter_google_oauth2_omniauth_authorize_path, method: :post, class: "auth-google google-sign-in", form: { data: { turbo: false } } do
      concat image_tag "google-g.png", width: 20, height: 20, alt: "", aria: { hidden: true }
      html.span { t("authentication.continue_with_google") }
    end)
    if local_assigns.fetch(:show_divider, true)
      html.div(class: "auth-divider") do
        html.span { "or use your email" }
      end
    end
  end
end
