class Stance < ApplicationRecord
  include Engagements::Engageable

  belongs_to :candidacy
  belongs_to :approach
  has_one :issue, through: :approach
  has_many :stance_evidences, dependent: :destroy
  has_many :communications, through: :stance_evidences

  validates :approach_id, uniqueness: { scope: :candidacy_id, message: "already has a stance from this candidacy" }

  def source_links
    evidence_links.to_s.split(/[,\s]+/).grep(Communication::WEB_ADDRESS).uniq
  end

  def source_count
    stance_evidences.size + source_links.size
  end

  def conflicting_evidence?
    stance_evidences.any? { |item| item.relation == "contradicts" }
  end

  def name
    approach.name + " - " + candidacy.election.name
  end
end
