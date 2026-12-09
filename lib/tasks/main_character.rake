namespace :main_character do
  desc "Preview same-race candidacies of consolidated Citizens as JSON; APPLY=/path/to/plan.json applies the plan (PERFORMED_BY required)"
  task consolidate_candidacies: :environment do
    if ENV["APPLY"].present?
      puts JSON.pretty_generate(CandidacyConsolidation.apply(JSON.parse(File.read(ENV.fetch("APPLY"))), performed_by: ENV.fetch("PERFORMED_BY")))
    else
      puts JSON.pretty_generate(CandidacyConsolidation.preview)
    end
  end

  desc "Preview confirmed Citizen consolidations as JSON; APPLY=/path/to/plan.json applies that exact plan (PERFORMED_BY required)"
  task consolidate_citizens: :environment do
    if ENV["APPLY"].present?
      result = CitizenConsolidation.apply(JSON.parse(File.read(ENV.fetch("APPLY"))), performed_by: ENV.fetch("PERFORMED_BY"))
      puts JSON.pretty_generate(result)
    else
      puts JSON.pretty_generate(CitizenConsolidation.preview)
    end
  end

  desc "Send real citizens to MainCharacter, adopt the codes it assigns, and fetch their names (needs main_character-client, MAIN_CHARACTER_ENDPOINT, MAIN_CHARACTER_API_TOKEN, MAIN_CHARACTER_SCOPE)"
  task sync_citizens: :environment do
    sync = MainCharacterCitizenSync.new
    counts = Hash.new(0)
    placed = []
    MainCharacterCitizenSync.citizens.find_each do |citizen|
      state = sync.call(citizen).state
      counts[state] += 1
      placed << citizen if state == "synced"
    end
    puts MainCharacterSync::STATES.filter_map { |state| "#{state}: #{counts[state]}" if counts[state].positive? }.join(", ").presence || "No real citizens."
    # Newly placed citizens show their MainCharacter names now rather than after the daily revalidation.
    names = MainCharacterNames.new
    placed.each_slice(MainCharacter::Client::DISPLAY_BATCH_LIMIT) { names.refresh it }
  end

  desc "Import a timed sample (mode random, same_names or jev) of real citizens whose names MainCharacter can read, listing the rest in tmp/main_character_name_overflow.csv (needs main_character-client, MAIN_CHARACTER_ENDPOINT, MAIN_CHARACTER_API_TOKEN, MAIN_CHARACTER_SCOPE)"
  task :import_sample, [ :limit, :mode ] => :environment do |_, args|
    MainCharacterImportSample.new(limit: Integer(args.fetch(:limit, 100)), mode: args.fetch(:mode, "random")).call
  end

  desc "Ask Jev to read the parts of each name the name-shape switch doesn't accept and store them for the sync, listing every reading in tmp/main_character_name_readings.csv (needs main_character-client, TYPESAFE_API_KEY)"
  task read_overflow: :environment do
    MainCharacterOverflowReading.new.call
  end

  desc "Send names Jev couldn't read to MainCharacter's reviewers and take up their decisions (needs main_character-client, MAIN_CHARACTER_ENDPOINT, MAIN_CHARACTER_API_TOKEN)"
  task review_names: :environment do
    puts MainCharacterNameReview.new.call.map { |outcome, count| "#{outcome}: #{count}" }.join(", ").presence || "No names waiting for review."
  end

  desc "Fetch the names MainCharacter authorizes for every real citizen into main_character_names (needs MAIN_CHARACTER_ENDPOINT, MAIN_CHARACTER_API_TOKEN, MAIN_CHARACTER_SCOPE)"
  task refresh_names: :environment do
    puts MainCharacterNames.new.revalidate.map { |purpose, result| "#{purpose}: #{result}" }.join(", ")
  end

  desc "Apply MainCharacter name changes from its event feed to main_character_names"
  task poll_names: :environment do
    puts MainCharacterNames.new.poll.map { |purpose, result| "#{purpose}: #{result}" }.join(", ")
  end

  desc "Adopt MainCharacter place codes for countries, states, counties and incorporated places, keeping Ascent's codes as aliases " \
       "(needs main_character-client, MAIN_CHARACTER_ENDPOINT, MAIN_CHARACTER_API_TOKEN; municipalities need imported TIGER place GEOIDs)"
  task sync_places: :environment do
    outcomes = MainCharacterPlaceSync.new.call
    outcomes.group_by { it.record.class.name }.each do |model, group|
      puts "#{model}: #{group.group_by(&:state).map { |state, items| "#{state} #{items.size}" }.join(", ")}"
    end
    problems = outcomes.reject { %w[adopted unchanged].include?(it.state) || it.detail == "not an incorporated Census place" }
    problems.first(50).each { puts "  #{it.state} #{it.record.class.name} #{it.record.id} #{it.record.entity_code}: #{it.detail}" }
    puts "  ...and #{problems.size - 50} more" if problems.size > 50
  end
end
