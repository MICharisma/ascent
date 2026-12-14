# How far MainCharacterNames has read MainCharacter's event feed, per display purpose.
class MainCharacterFeedCursor < ApplicationRecord
  validates :purpose, inclusion: { in: MainCharacterName::PURPOSES }, uniqueness: true
end
