output_buffer << Views::Authentication::RizzSignup.new(@handoff, @voter).render_in(self) do |account|
  account.signed_in_notice @signed_in_voter if @signed_in_voter
  account.google_link if google_proof_enabled?
  account.signup_form minimum_password_length, handle_taken: @suggested_username_taken
  account.cancel rizz_create_cancel_path, label: t("rizz_auth.creations.new.cancel")
end
