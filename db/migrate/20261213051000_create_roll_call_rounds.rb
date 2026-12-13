class CreateRollCallRounds < ActiveRecord::Migration[8.1]
  def change
    create_table :roll_call_rounds, id: :uuid do |t|
      t.references :owner, type: :uuid, polymorphic: true, null: false
      t.string :game_type, null: false
      t.jsonb :questions, null: false
      t.integer :position, default: 0, null: false
      t.datetime :question_started_at, :paused_at, :finished_at
      t.integer :question_elapsed_ms, default: 0, null: false
      t.timestamps
    end
    create_table :roll_call_attempts, id: :uuid do |t|
      t.references :round, type: :uuid, null: false, foreign_key: { to_table: :roll_call_rounds }, index: false
      t.integer :round_position, null: false
      t.string :game_type, :practice_key, null: false
      t.uuid :subject_entity_id, null: false
      t.uuid :chosen_entity_id
      t.boolean :is_correct, null: false
      t.integer :time_elapsed_ms, :correct_streak, null: false
      t.datetime :due_at, null: false
      t.timestamps
      t.index [:round_id, :round_position], unique: true
      t.index [:practice_key, :created_at, :id]
    end
  end
end
