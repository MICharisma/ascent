output_buffer << Phlex::HTML.render_in(self) do |html|
  concat(render layout: "devise/shared/card", locals: { title: "Change your password", description: "Choose a new password for your Ascent account." } do
    html.render html.partial("devise/shared/error_messages", resource: resource)
    concat(form_for resource, as: resource_name, url: password_path(resource_name), html: { method: :put, class: "auth-form" } do |form|
      concat form.hidden_field :reset_password_token
      concat auth_field form, :password, type: :password, label: "New password", autofocus: true, autocomplete: "new-password", required: true,
        minlength: @minimum_password_length, hint: "At least #{@minimum_password_length} characters."
      concat auth_field form, :password_confirmation, type: :password, label: "Confirm new password", autocomplete: "new-password", required: true
      concat form.button "Change my password", class: "auth-submit"
    end)
    html.render html.partial("devise/shared/links")
  end)
end
