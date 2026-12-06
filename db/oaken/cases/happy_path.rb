# frozen_string_literal: true

# Ascent working as intended: three voters live in Camillus, NY, build mountains for the races on
# their ballot, fill in their profiles, and post shout-outs and slates a moderator has approved.
# Nothing waits in the moderation queue. The team's existing scenarios are folded in: the demo
# crowd for the Camillus election, the New York Civic Forum profiles, and the mountain shapes.
#
# Sign in as lab.voter1@example.test, lab.steward@example.test or lab.admin@example.test.

seed "base"

HOME_ELECTION = "Camillus General Election 2026" unless defined?(HOME_ELECTION)

residents = [ voters.resident1, voters.resident2, voters.resident3 ]

# The reference seeds supply Camillus; a test database without them gets a small stand-in town.
home_election = Election.find_by(name: HOME_ELECTION) || begin
  election = FactoryBot.create(:election, election_date: Date.new(2026, 11, 3), status: "upcoming")
  3.times do
    race = FactoryBot.create(:race, :active, election: election)
    3.times { FactoryBot.create(:candidacy, race: race) }
  end
  election
end

section :residences do
  residents.each do |voter|
    voter.claim_residence!(home_election.jurisdiction) unless voter.residences.current.exists?
    voter.engagements.find_or_create_by!(engageable: home_election, kind: "follow")
  end
end

section :mountains do
  ballot_races = residents.first.ballot.races.select { it.candidacies.size >= 2 }
  appeal = ballot_races.flat_map(&:candidacies).to_h { [ it.id, corpus.random.rand(120..440) ] }
  ratings_for = ->(race) { race.candidacies.to_h { [ it.id, corpus.rating(appeal[it.id]) ] } }

  residents.each_with_index do |voter, index|
    # The first resident saves most of the ballot and leaves the next race half done.
    races = ballot_races.first(index.zero? ? [ 6, ballot_races.size - 1 ].min : 3)
    races.each do |race|
      Mountain.new(voter: voter, race: race).publish!(ratings: ratings_for.(race), baseline: 250 + index * 25)
    end
    next_race = ballot_races[races.size]
    Mountain.new(voter: voter, race: next_race).revise_draft!(ratings: ratings_for.(next_race), baseline: 240) if index.zero? && next_race
  end
end

section :profiles do
  residents.each_with_index do |voter, index|
    corpus.statements(index == 2 ? 1 : 2).each { voter.voter_statements.create!(body: it) }
    corpus.links(index == 2 ? 0 : 2).each { |label, url| voter.voter_links.create!(label: label, url: url) }
  end
end

real_candidates = home_election.candidacies.includes(:citizen).map(&:citizen).reject(&:fictional?).uniq
issues = Issue.order(:title).first(3).presence || Array.new(3) { FactoryBot.create(:issue) }

section :shout_outs do
  residents.each_with_index do |voter, index|
    [ [ real_candidates[index], corpus.shout_out(index) ], [ issues[index], corpus.issue_shout_out(index) ] ].each do |target, message|
      next unless target

      draft = ShoutOutDraft.create!(author: voter, targets: [ target ], message: message, blast: "plain", boom: "still")
      approve ShoutOutSubmission.call(draft: draft, revision: draft.lock_version)
    end
  end
end

section :slates do
  residents.first(2).each_with_index do |voter, index|
    name, description = corpus.slate(index)
    slate = TierLists::List.create!(name: name, description: description, owner: voter, privacy: :unreviewed)
    real_candidates.rotate(index).first(4).each do |citizen|
      slate.listed_items.create!(content: citizen, designation: citizen.display_name, privacy: :unreviewed)
    end
    slate.listed_items.create!(content: issues[index], designation: issues[index].title, privacy: :unreviewed)
    approve slate
    slate.listed_items.each { approve it }
  end
end

section :existing_scenarios do
  require Rails.root.join("db/seeds/demo_election_seeder")
  DemoElectionSeeder.new(home_election).seed!

  if State.exists?(name: "New York")
    require Rails.root.join("db/seeds/profile_scenario_seeder")
    ProfileScenarioSeeder.new.seed!
  end

  %i[mountain_scenario crowded_primary_mountain knife_edge_mountain enthusiastic_mountain selective_mountain polarized_mountain]
    .each { FactoryBot.create(it) }

  # Channels the scenarios add arrive pending review; the steward clears them.
  Channel.where(review_status: "pending").find_each { approve it }
end
