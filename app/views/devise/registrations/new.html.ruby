output_buffer << Views::Authentication::Access.new("Sign up", "Make room for your perspective.").render_in(self) do |account|
  account.registration_options
  account.registration_form @minimum_password_length
  account.help_links
end
