output_buffer << Phlex::HTML.render_in(self) do |html|
  concat(render layout: "devise/shared/card", locals: { title: "Log in", description: "Pick up where you left off." } do
    if Voter.google_sign_in_available? || RizzSignIn.enabled?
      html.div(class: "auth-form") do
        html.render html.partial("devise/shared/google", show_divider: false)
        html.render html.partial("devise/shared/rizz")
      end
      html.div(class: "auth-divider") do
        html.span { "or use your email" }
      end
    end
    concat(form_for resource, as: resource_name, url: session_path(resource_name), html: { class: "auth-form" } do |form|
      concat auth_field form, :email, type: :email, autofocus: true, autocomplete: "email", required: true
      concat auth_field form, :password, type: :password, autocomplete: "current-password", required: true
      html.div(class: "auth-options") do
        if devise_mapping.rememberable?
          concat(form.label :remember_me, class: "auth-remember" do
            concat form.check_box :remember_me
            html.span { "Remember me" }
          end)
        end
        concat link_to "Forgot your password?", new_password_path(resource_name)
      end
      concat form.button "Log in", class: "auth-submit"
    end)
    html.render html.partial("devise/shared/links")
  end)
end
