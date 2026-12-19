output_buffer << Phlex::HTML.render_in(self) do |html|
  concat(render layout: "devise/shared/card", locals: { title: "Confirm your email", description: "Need another confirmation link? We'll send it to your inbox." } do
    html.render html.partial("devise/shared/error_messages", resource: resource)
    concat(form_for resource, as: resource_name, url: confirmation_path(resource_name), html: { method: :post, class: "auth-form" } do |form|
      concat auth_field form, :email, type: :email, autofocus: true, autocomplete: "email", required: true
      concat form.button "Resend confirmation instructions", class: "auth-submit"
    end)
    html.render html.partial("devise/shared/links")
  end)
end
