# frozen_string_literal: true

# Run by bin/lab against an ascent_lab_* database; see lib/ascent/lab/manager.rb.
namespace :lab do
  task guard: :environment do
    database = ActiveRecord::Base.connection_db_config.database
    abort "lab tasks only run in development" unless Rails.env.development?
    abort "lab tasks only run against an ascent_lab_* database, not #{database}" unless database.match?(Ascent::Lab::Manager::LAB_DB_PATTERN)
  end

  desc "Bring a lab database up to the current schema without rewriting db/schema.rb"
  task migrate: :guard do
    ActiveRecord::Tasks::DatabaseTasks.migrate if ActiveRecord::Base.connection_pool.migration_context.needs_migration?
  end

  desc "Load an Oaken case from db/oaken/cases into the active lab database"
  task :seed, [ :profile ] => :migrate do |_task, args|
    profile = args[:profile].to_s
    cases = Rails.root.glob("db/oaken/cases/*.rb").map { it.basename(".rb").to_s }
    abort "Choose a case: #{cases.join(', ')}" unless cases.include?(profile)

    Oaken.seed("cases/#{profile}")
    puts "Loaded cases/#{profile} into #{ActiveRecord::Base.connection_db_config.database} (SCENARIO_SEED=#{ENV.fetch('SCENARIO_SEED', 'default')})."
  end
end
