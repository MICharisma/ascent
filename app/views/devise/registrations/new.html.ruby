output_buffer << Phlex::HTML.render_in(self) do |html|
  concat(render layout: "devise/shared/card", locals: { title: "Sign up", description: "Make room for your perspective." } do
    html.render html.partial("devise/shared/google")
    html.render html.partial("devise/shared/error_messages", resource: resource)
    concat(form_for resource, as: resource_name, url: registration_path(resource_name), html: { class: "auth-form" } do |form|
      html.div(class: "auth-name-fields") do
        concat auth_field form, :first_name, autocomplete: "given-name", autofocus: true, required: true
        concat auth_field form, :last_name, autocomplete: "family-name", required: true
      end
      concat auth_field form, :email, type: :email, autocomplete: "email", required: true
      concat auth_field form, :password, type: :password, autocomplete: "new-password", required: true,
        minlength: @minimum_password_length, hint: "At least #{@minimum_password_length} characters."
      concat auth_field form, :password_confirmation, type: :password, label: "Confirm password", autocomplete: "new-password", required: true
      concat form.button "Sign up", class: "auth-submit"
      html.p(class: "auth-hint") { "We'll email you a link to confirm your account." }
    end)
    html.render html.partial("devise/shared/links")
  end)
end
