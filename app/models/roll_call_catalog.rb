class RollCallCatalog
  def self.type = "Citizen"

  def self.entities(mode, ids: nil)
    candidacies = Candidacy.joins(race: :election).where(elections: { is_mock: false })
    citizens = Citizen.real.with_names.where(id: candidacies.select(:citizen_id))
    # Draw once. Reusing a random subquery would attach clues to a different sample.
    ids ||= citizens.reorder(Arel.sql("RANDOM()")).limit(120).pluck(:id)
    citizens = citizens.where(id: ids)
    clues = mode == "connections" ? associations(candidacies.where(citizen_id: ids)) : {}
    citizens.filter_map do |citizen|
      name = citizen.display_name
      next if name.blank? || name == MainCharacterNames::NEUTRAL

      RollCall::Entity.new(citizen.id, name, clues.fetch(citizen.id, {}))
    end
  end

  def self.associations(candidacies)
    by_citizen = Hash.new { |rows, id| rows[id] = {} }
    candidacies.includes(:ballot_lines, race: [:election, { office: [:position, { jurisdiction: :jurisdictionable }] }]).each do |entry|
      clues = by_citizen[entry.citizen_id]
      election = entry.race.election
      clues["candidacy/#{entry.id}"] = "Contested · #{entry.race.office.name} · #{election.election_date}"
      entry.ballot_lines.each do |line|
        clues["ballot_line/#{line.id}"] = "Ballot line · #{line.label} · #{election.name}"
      end
    end
    by_citizen
  end
end
