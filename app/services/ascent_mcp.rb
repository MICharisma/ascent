require "mixing_board/wire_resource"

module AscentMcp
  extend MixingBoard::WireResource

  ENV_PREFIX = "ASCENT"
  DEV_HOST = "build.ascent.ing"
  TEST_HOST = "ascent.test"
  READ = MixingBoard::Privileges::EVIDENCE_SCOPES.fetch(:read)
  WRITE = MixingBoard::Privileges::EVIDENCE_SCOPES.fetch(:write)
end
