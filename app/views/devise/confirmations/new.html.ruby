output_buffer << Views::Authentication::Access.new("Confirm your email", "Need another confirmation link? We'll send it to your inbox.").render_in(self) do |account|
  account.email_instructions voter_confirmation_path, "Resend confirmation instructions"
  account.help_links
end
