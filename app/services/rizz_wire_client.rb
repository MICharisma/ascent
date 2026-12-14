require "mixing_board/wire_client"

class RizzWireClient < MixingBoard::WireClient
  def self.resource = AscentMcp.resource

  def self.account_for(sub, epoch)
    binding = VoterRizzBinding.active.includes(:voter).find_by(rizz_sub: sub)
    binding.voter if binding && epoch >= binding.rizz_session_epoch
  end
end
