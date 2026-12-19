output_buffer << Phlex::HTML.render_in(self) do |html|
  concat(render layout: "devise/shared/card", locals: { title: "Forgot your password?", description: "Enter your email and we'll send you a reset link." } do
    html.render html.partial("devise/shared/error_messages", resource: resource)
    concat(form_for resource, as: resource_name, url: password_path(resource_name), html: { method: :post, class: "auth-form" } do |form|
      concat auth_field form, :email, type: :email, autofocus: true, autocomplete: "email", required: true
      concat form.button "Send me reset password instructions", class: "auth-submit"
    end)
    html.render html.partial("devise/shared/links")
  end)
end
