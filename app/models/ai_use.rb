# frozen_string_literal: true

# A metered AI call. LoudSpeakingModule hands each one to `record!` (see
# config/initializers/loud_speaking_module.rb); rows are written once and never changed.
class AiUse < ApplicationRecord
  belongs_to :actor, polymorphic: true, optional: true

  scope :failed, -> { where.not(error: nil) }

  def self.record!(usage)
    create!(usage.to_h.slice(:feature, :model, :input_tokens, :output_tokens, :latency_ms, :estimated_usd, :error)
      .merge(actor: usage.actor.is_a?(ActiveRecord::Base) ? usage.actor : nil))
  end

  def readonly? = persisted?
end
