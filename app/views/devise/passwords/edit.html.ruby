output_buffer << Views::Authentication::Access.new("Change your password", "Choose a new password for your Ascent account.").render_in(self) do |account|
  account.password_reset @minimum_password_length
  account.help_links
end
