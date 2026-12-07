# frozen_string_literal: true

# Every metered AI call is stored as an AiUse. Ascent names no model prices yet, so uses are recorded
# with tokens and no estimated cost; add a model to `config.rates` (US dollars per million tokens) once
# its price is known.
LoudSpeakingModule.configure do |config|
  config.meter = ->(usage) { AiUse.record!(usage) }
end
