class VoterStatement < ApplicationRecord
  include OrderedVoterContent
  include ModeratedVoterContent

  normalizes :body, with: -> { PlainText::NORMALIZER.call(it).strip }
  validates :body, presence: true

  def admin_display
    { type_label: "Profile statement", title: "Statement by #{voter.full_name}", content: body }
  end
end
