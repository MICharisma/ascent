class Topic < ApplicationRecord
  include Engagements::Engageable
  include Titled
  has_many :issues
  has_many :approaches, through: :issues
  has_many :stances, through: :issues
end
