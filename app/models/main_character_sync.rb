# A Citizen's standing with MainCharacter. States:
#   pending       not yet sent
#   synced        placed in a MainCharacter entity, whose code the citizen adopted
#   review        held by MainCharacter until someone decides an identity review
#   merge_needed  MainCharacter placed the citizen in an entity another Citizen holds
#   failed        the last attempt could not reach MainCharacter or conflicted
#   skipped       nothing MainCharacter can import (fictional, or no name)
#   held          the name's parts need a reading, or triage, before it goes to MainCharacter
class MainCharacterSync < ApplicationRecord
  STATES = %w[pending synced review merge_needed failed skipped held].freeze

  belongs_to :citizen

  validates :state, inclusion: { in: STATES }
  validates :citizen_id, uniqueness: true
end
