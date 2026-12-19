output_buffer << Views::Authentication::Claim.new(
  "Connect to Rizz", "#{@handoff.speaker_label} wants to connect to your Ascent account. Confirm it's you first."
).render_in(self) do |account|
  account.signed_in_notice @signed_in_voter if @signed_in_voter
  account.confirm_with_google if google_proof_enabled?
  account.confirm_with_password @signed_in_voter
  account.cancel rizz_claim_cancel_path
end
