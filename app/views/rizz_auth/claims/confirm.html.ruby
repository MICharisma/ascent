output_buffer << Views::Authentication::Claim.new(
  "Connect to Rizz", "Check both sides before you connect."
).render_in(self) do |account|
  account.accounts @voter, @handoff
  account.connection_notice @handoff
  account.confirm_or_cancel
end
