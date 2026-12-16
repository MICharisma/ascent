# frozen_string_literal: true

# Ascent at volume, for timing the pages that read through long associations. About 12,000 New
# Yorkers have saved mountains for the four statewide races of the New York General Election 2026,
# roughly 40,000 mountains and 120,000 ratings, with one in ten counted as out-of-state visitors.
# Housing & Development holds 300 regional issues with 900 approaches, the statewide and Camillus
# candidates' stances on thousands of them, and the state laws that enacted some.
#
# The pages this loads up: the topic and its issues, the election, each statewide race with its
# results and candidate cards, /mountains, and the lab residents' ballots.
#
# VOLUME_VOTERS sets the crowd size (default 12,000). Sign in as lab.voter1@example.test, whose
# ballot includes the statewide races.

require Rails.root.join("lib/ascent/lab/housing_agenda")

seed "base"

random = corpus.random
crowd_size = Integer(ENV.fetch("VOLUME_VOTERS", 12_000))
statewide = Election.find_by!(name: "New York General Election 2026")
races = statewide.races.includes(:candidacies, office: :position).to_a
# How much of the crowd saves a mountain in each race: the top of the ticket draws the most.
turnout = { "Governor" => 0.95, "Lieutenant Governor" => 0.85, "Attorney General" => 0.8, "Comptroller" => 0.75 }
appeal = races.flat_map(&:candidacies).to_h { [ it.id, random.rand(140..380) ] }

places_in = ->(state_names, town_names = nil) do
  towns = Municipality.joins(:state).where(states: { name: state_names })
  towns = towns.where(name: town_names) if town_names
  Jurisdiction.where(jurisdictionable_type: "Municipality", jurisdictionable_id: towns.select(:id)).ids
end

# A mountain for one race: a baseline near the middle of the scale and a rating for every
# candidate, with the voter's favorite lifted above the rest.
mountain_for = ->(race) do
  favorite = race.candidacies.max_by { appeal[it.id] + random.rand(0..200) }
  ratings = race.candidacies.to_h { [ it.id, corpus.rating(appeal[it.id] + (it == favorite ? 120 : 0)) ] }
  [ ratings, corpus.rating(260) ]
end

section :residents_on_the_statewide_ballot do
  [ voters.resident1, voters.resident2, voters.resident3 ].each do |voter|
    voter.claim_residence!(home_election.jurisdiction) unless voter.residences.current.exists?
    voter.engagements.find_or_create_by!(engageable: statewide, kind: "follow")
    races.each do |race|
      ratings, baseline = mountain_for.(race)
      Mountain.new(voter: voter, race: race).publish!(ratings: ratings, baseline: baseline)
    end
  end
end

# Inserted in bulk: building 12,000 accounts and 40,000 mountains one record at a time would take
# hours. The rows match what Mountain#publish! and Voter#claim_residence! write, and the
# residents above go through those methods.
section :statewide_crowd do
  password = Devise::Encryptor.digest(Voter, SecureRandom.base58(24))
  new_york = places_in.("New York")
  big_cities = places_in.("New York", %w[New\ York\ City Buffalo Rochester Yonkers Syracuse Albany Schenectady Utica New\ Rochelle White\ Plains])
  neighbors = places_in.([ "New Jersey", "Pennsylvania", "Connecticut", "Massachusetts", "Vermont" ])
  now = Time.current

  crowd_size.times.each_slice(2_000) do |slice|
    people = slice.map do |index|
      first_name = Faker::Name.first_name
      last_name = Faker::Name.last_name
      visitor = random.rand < 0.1
      # Saves cluster in the last two weeks before the election, with a long tail back six weeks.
      saved_at = now - (random.rand**2 * 42).days - random.rand(0..86_400).seconds
      {
        visitor: visitor,
        saved_at: saved_at,
        jurisdiction_id: (visitor ? neighbors : (random.rand < 0.35 ? big_cities : new_york)).sample(random: random),
        row: { first_name: first_name, last_name: last_name, encrypted_password: password,
               email: "#{first_name}.#{last_name}.#{index}@example.test".downcase.delete("^a-z0-9.@"),
               invite_token: SecureRandom.base58(24), confirmed_at: saved_at - 1.day,
               created_at: saved_at - 1.day, updated_at: saved_at }
      }
    end

    voter_ids = Voter.insert_all!(people.pluck(:row), returning: :id).rows.flatten
    baselines = []
    ratings = []
    residences = people.zip(voter_ids).map do |person, voter_id|
      races.each do |race|
        next unless random.rand < turnout.fetch(race.office.position.title)

        race_ratings, baseline = mountain_for.(race)
        stamps = { created_at: person[:saved_at], updated_at: person[:saved_at] }
        baselines << { voter_id: voter_id, race_id: race.id, baseline: baseline,
                       counted_as: person[:visitor] ? "visitor" : "resident", **stamps }
        race_ratings.each { |candidacy_id, rating| ratings << { voter_id: voter_id, candidacy_id: candidacy_id, rating: rating, **stamps } }
      end

      started_on = person[:saved_at].to_date - random.rand(200..9_000)
      { voter_id: voter_id, jurisdiction_id: person[:jurisdiction_id], status: "active", started_on: started_on,
        registered_at: started_on.to_time, notes: "Claimed by the voter", created_at: person[:saved_at], updated_at: person[:saved_at] }
    end

    Residence.insert_all!(residences)
    VoterRaceBaseline.insert_all!(baselines)
    ratings.each_slice(10_000) { Rating.insert_all!(it) }
  end
end

section :housing_agenda do
  topic = Topic.find_by!(title: "Housing & Development")
  new_york = Jurisdiction.find_by!(jurisdictionable: State.find_by!(name: "New York"))
  legislature = GoverningBody.find_by(name: "New York State Legislature", jurisdiction: new_york) ||
    FactoryBot.create(:governing_body, :state_legislature, name: "New York State Legislature", jurisdiction: new_york,
      governance_type: GovernanceType.find_or_create_by!(name: "Legislature"))
  housing = AreaOfConcern.find_by(name: "Housing & Urban Development") || FactoryBot.create(:area_of_concern, :housing)

  approaches_by_region = Hash.new { |hash, region| hash[region] = [] }
  Ascent::Lab::HousingAgenda.issues.each do |title, description, approach_specs|
    issue = topic.issues.create!(title: title, description: description)
    region = title.split(" in ", 2).last
    approach_specs.each { |approach_title, detail| approaches_by_region[region] << issue.approaches.create!(title: approach_title, description: detail) }
  end
  everywhere = approaches_by_region.values.flatten

  # Statewide candidates take positions across the whole state; Camillus candidates stick to
  # Central New York. The explanations are the factory's, by priority.
  priorities = %i[high_priority medium_priority low_priority]
  plan = races.flat_map(&:candidacies).map { [ it, everywhere, 0.2 ] } +
    home_election.candidacies.map { [ it, approaches_by_region["Central New York"], 0.4 ] }
  stance_rows = plan.flat_map do |candidacy, approaches, share|
    approaches.sample((approaches.size * share).round, random: random).map do |approach|
      FactoryBot.attributes_for(:stance, priorities.sample(random: random))
        .slice(:priority_level, :explanation, :evidence_links)
        .merge(candidacy_id: candidacy.id, approach_id: approach.id, created_at: Time.current, updated_at: Time.current)
    end
  end
  stance_rows.each_slice(5_000) { Stance.insert_all!(it) }

  statuses = [ "enacted" ] * 7 + [ "pending" ] * 2 + [ "repealed" ]
  everywhere.sample((everywhere.size * 0.15).round, random: random).each do |approach|
    status = statuses.sample(random: random)
    enacted_on = Date.new(random.rand(2009..2025), random.rand(1..12), random.rand(1..28)) unless status == "pending"
    Policy.create!(governing_body: legislature, area_of_concern: housing, approach: approach, status: status,
      title: "#{approach.title} (Chapter #{random.rand(12..780)}, Laws of #{enacted_on&.year || 2026})",
      description: "#{approach.description} Applies in #{approach.issue.title.split(" in ", 2).last}.",
      enacted_date: enacted_on,
      expiration_date: ([ enacted_on + random.rand(2..8).years, Date.current ].min if status == "repealed"))
  end
end

section :summary do
  # Bulk-loaded tables have no planner statistics until autovacuum reaches them, and without them
  # the results queries pick plans a hundred times slower.
  ActiveRecord::Base.connection.execute("ANALYZE")
  topic = Topic.find_by!(title: "Housing & Development")
  puts "volume_stress: #{statewide.mountain_count} mountains and #{Rating.for_election(statewide).count} ratings " \
       "in #{statewide.name}; #{topic.issues.count} issues, #{Approach.by_topic(topic).count} approaches, " \
       "#{Stance.where(approach: Approach.by_topic(topic)).count} stances and " \
       "#{Policy.where(approach: Approach.by_topic(topic)).count} laws under #{topic.title}."
end
