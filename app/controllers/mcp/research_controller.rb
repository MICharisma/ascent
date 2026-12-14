require "mixing_board/wire_controller"

module Mcp
  class ResearchController < MixingBoard::WireController
    self.wire_app = AscentMcp
    self.realm = "Ascent"
    self.resource_name = "Ascent campaign research"
  end
end
