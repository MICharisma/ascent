# frozen_string_literal: true

# The signed-in home needs progress for the whole ballot, but names for only three races.
class BallotPreview
  attr_reader :ballot

  def initialize(ballot)
    @ballot = ballot
    @ids = ballot.races.except(:includes).reorder("elections.election_date", :id).pluck(:id)
    @progress = @ids.empty? ? {} : ballot.voter.mountain_progress(Race.where(id: @ids))
  end

  def total
    @ids.size
  end

  def saved
    @progress.values.count("saved")
  end

  def state(race)
    @progress.fetch(race.id, "not_started")
  end

  # Keep election order within each group, leading with unfinished mountains.
  def races
    @races ||= begin
      groups = @ids.group_by { @progress.fetch(it, "not_started") }
      ordered = groups.values_at("started", "not_started", "saved").compact.flatten
      Race.with_naming_details.in_order_of(:id, ordered.first(3)).to_a
    end
  end
end
