output_buffer << Views::Authentication::Access.new("Log in", "Pick up where you left off.").render_in(self) do |account|
  account.sign_in_options
  account.sign_in_form
  account.help_links
end
