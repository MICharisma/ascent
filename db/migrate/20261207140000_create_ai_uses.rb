# frozen_string_literal: true

# One row per metered AI call, as LoudSpeakingModule reports it: who it served, which feature and model,
# the tokens and time it took, its estimated cost (null when unknown) and the error when it failed.
class CreateAiUses < ActiveRecord::Migration[8.1]
  def change
    create_table :ai_uses, id: :uuid do |t|
      t.references :actor, polymorphic: true, type: :uuid, index: false
      t.string :feature, null: false
      t.string :model
      t.integer :input_tokens
      t.integer :output_tokens
      t.integer :latency_ms
      t.decimal :estimated_usd, precision: 20, scale: 10
      t.string :error
      t.datetime :created_at, null: false

      t.index [ :actor_type, :actor_id, :created_at ], name: "index_ai_uses_on_actor_and_time"
      t.index [ :feature, :created_at ]
      t.check_constraint "input_tokens >= 0 AND output_tokens >= 0 AND latency_ms >= 0", name: "ai_uses_counts_not_negative"
    end
  end
end
