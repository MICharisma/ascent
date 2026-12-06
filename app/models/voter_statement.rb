class VoterStatement < ApplicationRecord
  include OrderedVoterContent

  normalizes :body, with: -> { PlainText::NORMALIZER.call(it).strip }
  validates :body, presence: true
end
