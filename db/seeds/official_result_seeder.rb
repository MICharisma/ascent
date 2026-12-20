# Certified results for finished races, one sourced file per race under races/<year>/<office>/results/.
# Each file names its race and candidacies by entity code, so results attach to the records the
# manifests imported, aliases included. Votes for candidates Ascent doesn't hold, like write-ins,
# count toward the total but get no record.
class OfficialResultSeeder
  DATA_GLOBS = [
    [ "races", "2026", "senate", "results", "*.yml" ],
    [ "races", "2026", "house", "results", "*.yml" ],
    [ "races", "2026", "local", "results", "*.yml" ]
  ].freeze

  class Error < StandardError; end

  def self.paths
    DATA_GLOBS.flat_map { |parts| SeedDataPaths.glob(*parts) }.sort
  end

  def self.seed(paths = self.paths)
    importer = Seeds::LibraryImporter.new
    count = paths.sum { |path| seed_result(YAML.load_file(path).fetch("result"), importer:, location: path) }

    puts "Seeded #{count} official results across #{paths.count} races"
  end

  def self.seed_result(data, importer: Seeds::LibraryImporter.new, location: nil)
    race = resolve(importer, "Race", data.fetch("race"), location)
    total = data.fetch("total_votes")
    candidates = data.fetch("candidates")
    check_total!(candidates, data.fetch("other_votes", []), total, location)

    ApplicationRecord.transaction do
      race.update!(decided_by: data.fetch("decided_by"), status: "completed")
      candidates.each do |candidate|
        candidacy = resolve(importer, "Candidacy", candidate.fetch("candidacy"), location)
        votes = candidate.fetch("votes")

        OfficialResult.find_or_initialize_by(race: race, candidacy: candidacy)
                      .update!(votes: votes, vote_share: share(votes, total), winner: candidate.fetch("winner", false))
      end
    end

    candidates.size
  end

  def self.resolve(importer, type, code, location)
    importer.resolve_code(type, code) || raise(Error, "#{location}: no #{type} has the code #{code}")
  end
  private_class_method :resolve

  # The candidates and the other lines must add up to the certified total, so a typo can't slip in.
  def self.check_total!(candidates, other_votes, total, location)
    counted = (candidates + other_votes).sum { it.fetch("votes") }
    raise Error, "#{location}: votes add up to #{counted}, but the certified total is #{total}" unless counted == total
  end
  private_class_method :check_total!

  def self.share(votes, total)
    (votes * 100.0 / total).round(2)
  end
  private_class_method :share
end
