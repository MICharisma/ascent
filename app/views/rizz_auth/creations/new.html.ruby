output_buffer << Phlex::HTML.render_in(self) do |html|
  scope = "rizz_auth.creations.new"
  concat(render layout: "devise/shared/card", locals: { title: t(:title, scope: scope), description: t(:description, scope: scope) } do
    if @signed_in_voter
      html.p(class: "auth-hint", role: "status") { t(:signed_in_notice, scope: scope, account: @signed_in_voter.handle || RizzSignIn.mask_email(@signed_in_voter.email)) }
    end
    if google_proof_enabled?
      content_for :head do
        html.link(rel: "stylesheet", href: "https://fonts.googleapis.com/css2?family=Google+Sans:wght@500;600&display=swap")
      end
      html.div(class: "auth-google-callout") do
        if @handoff.google_uid.present?
          html.p(class: "auth-hint", role: "status") { t(:google_linked, scope: scope) }
        else
          html.p(class: "auth-google-callout-title") { t(:google_summary, scope: scope) }
          html.p(class: "auth-hint") { t(:google_hint, scope: scope, email: RizzSignIn.mask_email(@handoff.email)) }
          concat(button_to "/auth/rizz/claim/google", method: :post, class: "auth-google google-sign-in auth-google--prominent", form: { data: { turbo: false } } do
            concat image_tag "google-g.png", width: 22, height: 22, alt: "", aria: { hidden: true }
            html.span { t(:google_button, scope: scope) }
          end)
        end
      end
    end
    html.render html.partial("devise/shared/error_messages", resource: @voter)
    concat(form_with model: @voter, scope: :voter, url: rizz_create_path, class: "auth-form", data: { turbo: false } do |form|
      concat auth_field form, :email, type: :email, value: @handoff.email, readonly: true, hint: t(:email_hint, scope: scope)
      html.div(class: "auth-name-fields") do
        concat auth_field form, :first_name, label: t(:first_name, scope: scope), autocomplete: "given-name", required: true
        concat auth_field form, :last_name, label: t(:last_name, scope: scope), autocomplete: "family-name", required: true
      end
      concat auth_field form, :username, type: :text, label: t(:handle, scope: scope), autocomplete: "username", required: true, minlength: 3, maxlength: 24, pattern: "[A-Za-z0-9_]{3,24}", hint: t(:handle_hint, scope: scope)
      if @suggested_username_taken
        html.p(class: "auth-hint", role: "status") { t(:handle_taken, scope: scope, handle: @voter.username) }
      end
      concat auth_field form, :display_name, type: :text, label: t(:display_name, scope: scope), autocomplete: "nickname", required: true, maxlength: 60
      html.details(class: "auth-field", open: @voter.errors[:password].any? || @voter.errors[:password_confirmation].any?) do
        html.summary { t(:password_summary, scope: scope) }
        concat auth_field form, :password, type: :password, autocomplete: "new-password", required: false, hint: t(:password_hint, scope: scope, minimum: minimum_password_length)
        concat auth_field form, :password_confirmation, type: :password, label: t(:password_confirmation, scope: scope), autocomplete: "new-password", required: false
      end
      concat form.submit t(:submit, scope: scope), class: "auth-submit"
    end)
    html.div(class: "auth-links") { button_to t(:cancel, scope: scope), rizz_create_cancel_path, method: :post, class: "auth-cancel" }
  end)
end
