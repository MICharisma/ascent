class Topic < ApplicationRecord
  include Engagements::Engageable
  include Titled
  has_many :issues
  has_many :approaches, through: :issues
  has_many :stances, through: :issues

  # One topic per name: "Public Safety" and "public safety" are the same topic.
  validates :title, presence: true, uniqueness: { case_sensitive: false }
end
