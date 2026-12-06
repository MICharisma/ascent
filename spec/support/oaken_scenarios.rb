# frozen_string_literal: true

# Loads a lab case from db/oaken/cases into the test database: `load_oaken_scenario "cases/happy_path"`
# in an example tagged :oaken. A seed: pins the corpus, as SCENARIO_SEED does for bin/lab.
module OakenScenarios
  def load_oaken_scenario(*identifiers, seed: nil)
    previous_seed = ENV["SCENARIO_SEED"]
    ENV["SCENARIO_SEED"] = seed.to_s if seed
    Oaken.seed(*identifiers)
  ensure
    previous_seed.nil? ? ENV.delete("SCENARIO_SEED") : ENV["SCENARIO_SEED"] = previous_seed
  end
end

RSpec.configure do |config|
  config.include Oaken.loader.context, :oaken
  config.include OakenScenarios, :oaken
end
