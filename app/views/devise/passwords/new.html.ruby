output_buffer << Views::Authentication::Access.new("Forgot your password?", "Enter your email and we'll send you a reset link.").render_in(self) do |account|
  account.email_instructions voter_password_path, "Send me reset password instructions"
  account.help_links
end
