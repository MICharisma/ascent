output_buffer << Phlex::HTML.render_in(self) do |html|
  concat(render layout: "devise/shared/card", locals: { title: "Connect to Rizz", description: "#{@handoff.speaker_label} wants to connect to your Ascent account. Confirm it's you first." } do
    if @signed_in_voter
      html.p(class: "auth-hint", role: "status") do
        html.plain "This browser is signed in as "
        concat @signed_in_voter.handle || masked_email(@signed_in_voter.email)
        html.plain ". Confirm with Google or your password to continue."
      end
    end
    if google_proof_enabled?
      content_for :head do
        html.link(rel: "stylesheet", href: "https://fonts.googleapis.com/css2?family=Google+Sans:wght@500;600&display=swap")
      end
      concat(button_to "/auth/rizz/claim/google", method: :post, class: "auth-google google-sign-in auth-google--prominent", form: { data: { turbo: false } } do
        concat image_tag "google-g.png", width: 22, height: 22, alt: "", aria: { hidden: true }
        html.span { "Confirm with Google" }
      end)
      html.div(class: "auth-divider") do
        html.span { "or confirm with your password" }
      end
    end
    concat(form_with url: rizz_claim_verify_password_path, class: "auth-form" do |form|
      html.div(class: "auth-field") do
        concat form.label :email, "Email"
        concat form.email_field :email, value: @signed_in_voter&.email, autocomplete: "email", required: true, class: "auth-input"
      end
      html.div(class: "auth-field") do
        concat form.label :password, "Password"
        concat form.password_field :password, autocomplete: "current-password", required: true, class: "auth-input"
      end
      concat form.submit "Confirm with password", class: "auth-submit"
    end)
    html.div(class: "auth-links") { button_to "Cancel", rizz_claim_cancel_path, method: :post, class: "auth-cancel" }
  end)
end
