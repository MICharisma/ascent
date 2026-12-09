# The name MainCharacter authorizes Ascent to show for one Citizen and display purpose.
# MainCharacterNames keeps these rows in step with MainCharacter; rendering reads them and never
# calls MainCharacter.
#
# A current row with no display_name means MainCharacter has no name Ascent may show,
# so the page shows a neutral label. An invalidated row is waiting for a
# refetch and shows the neutral label too.
#
# display_parts splits display_name into pieces with roles, such as which is
# the family name. Null means MainCharacter doesn't know the name's structure.
# name_sort holds MainCharacterName.sort_keys, for sorting in SQL.
class MainCharacterName < ApplicationRecord
  PURPOSES = %w[referring].freeze

  belongs_to :citizen

  validates :purpose, inclusion: { in: PURPOSES }
  validates :state, inclusion: { in: %w[current invalidated] }

  def label
    display_name if state == "current"
  end

  def parts
    display_parts if label
  end

  # The keys Ascent sorts a name by (name_sort): the family name, then the
  # other names. A name whose structure MainCharacter doesn't know sorts by MainCharacter's
  # sort key, or the whole name.
  def self.sort_keys(display_name, display_parts, sort_key)
    return unless display_name
    return NameParts.sort_keys(display_parts) if display_parts
    [ sort_key.presence || display_name, "" ]
  end
end
