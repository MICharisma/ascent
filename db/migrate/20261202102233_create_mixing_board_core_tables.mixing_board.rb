# frozen_string_literal: true

# This migration comes from mixing_board (originally 20261201000001)
class CreateMixingBoardCoreTables < ActiveRecord::Migration[8.1]
  def change
    create_table :moderation_decisions, id: :uuid do |t|
      t.string :subject_type, null: false
      t.uuid :subject_id, null: false
      t.string :actor_type
      t.uuid :actor_id
      t.string :actor_kind, null: false
      t.jsonb :actor_metadata, null: false, default: {}
      t.string :decision_mode, null: false, default: "human"
      t.jsonb :roll_metadata, null: false, default: {}
      t.string :action, null: false
      t.string :from_status
      t.string :to_status, null: false
      t.integer :revision, null: false
      t.string :disposition, null: false
      t.string :severity, null: false, default: "none"
      t.string :policy_version
      t.string :nuance_codes, array: true, null: false, default: []
      t.text :internal_reason
      t.text :author_feedback
      t.jsonb :public_context
      t.jsonb :snapshot, null: false, default: {}
      t.uuid :supersedes_decision_id
      t.string :request_key
      t.datetime :created_at, null: false

      t.index [ :subject_type, :subject_id, :created_at ], name: "idx_moderation_decisions_subject"
      t.index [ :actor_type, :actor_id, :created_at ], name: "idx_moderation_decisions_actor"
      t.index [ :actor_type, :actor_id, :request_key ],
        unique: true,
        where: "request_key IS NOT NULL",
        name: "idx_moderation_decisions_request_key"
    end
    add_foreign_key :moderation_decisions, :moderation_decisions, column: :supersedes_decision_id, on_delete: :nullify

    create_table :moderation_reports, id: :uuid do |t|
      t.string :subject_type, null: false
      t.uuid :subject_id, null: false
      t.string :reporter_type
      t.uuid :reporter_id
      t.string :reason, null: false
      t.text :note
      t.string :resolution
      t.uuid :resolution_decision_id
      t.string :resolved_by_type
      t.uuid :resolved_by_id
      t.datetime :resolved_at
      t.timestamps

      t.index [ :subject_type, :subject_id, :reporter_type, :reporter_id ],
        unique: true,
        where: "resolved_at IS NULL",
        name: "idx_moderation_reports_open_reporter"
      t.index [ :resolved_at, :subject_type, :subject_id ], name: "idx_moderation_reports_resolved_subject"
    end
    add_foreign_key :moderation_reports, :moderation_decisions, column: :resolution_decision_id, on_delete: :nullify

    create_table :moderation_escalations, id: :uuid do |t|
      t.string :subject_type, null: false
      t.uuid :subject_id, null: false
      t.string :subject_owner_type
      t.uuid :subject_owner_id
      t.string :subject_label
      t.string :requested_by_type, null: false
      t.uuid :requested_by_id, null: false
      t.string :resolved_by_type
      t.uuid :resolved_by_id
      t.integer :revision, null: false
      t.string :captured_status, null: false
      t.text :reason, null: false
      t.jsonb :snapshot, null: false, default: {}
      t.string :resolution
      t.text :resolution_reason
      t.uuid :resolution_decision_id
      t.datetime :resolved_at
      t.string :request_key, null: false
      t.integer :lock_version, null: false, default: 0
      t.timestamps

      t.index [ :subject_type, :subject_id ],
        unique: true,
        where: "resolved_at IS NULL",
        name: "one_open_escalation_per_subject"
      t.index [ :requested_by_type, :requested_by_id, :request_key ],
        unique: true,
        name: "idx_moderation_escalations_request_key"
    end
    add_foreign_key :moderation_escalations, :moderation_decisions, column: :resolution_decision_id, on_delete: :nullify

    create_table :moderation_screenings, id: :uuid do |t|
      t.string :subject_type, null: false
      t.uuid :subject_id, null: false
      t.integer :revision, null: false
      t.string :text_digest, null: false
      t.string :mode, null: false
      t.string :provider, null: false
      t.string :model, null: false
      t.string :policy_version, null: false
      t.string :verdict, null: false
      t.float :risk_score
      t.string :top_hazard
      t.jsonb :hazards, null: false, default: {}
      t.jsonb :roll_metadata, null: false, default: {}
      t.boolean :override_locked, null: false, default: false
      t.integer :latency_ms
      t.datetime :created_at, null: false

      t.index [ :subject_type, :subject_id, :revision, :created_at ], name: "idx_moderation_screenings_subject_rev"
      t.index [ :text_digest, :policy_version ], name: "idx_moderation_screenings_digest_policy"
    end

    create_table :moderation_appeals, id: :uuid do |t|
      t.string :subject_type, null: false
      t.uuid :subject_id, null: false
      t.uuid :target_decision_id, null: false
      t.string :appellant_type, null: false
      t.uuid :appellant_id, null: false
      t.text :appellant_note
      t.string :status, null: false, default: "open"
      t.uuid :resolution_decision_id
      t.datetime :resolved_at
      t.timestamps

      t.index [ :subject_type, :subject_id ],
        unique: true,
        where: "status = 'open'",
        name: "one_open_appeal_per_subject"
    end
    add_foreign_key :moderation_appeals, :moderation_decisions, column: :target_decision_id, on_delete: :restrict
    add_foreign_key :moderation_appeals, :moderation_decisions, column: :resolution_decision_id, on_delete: :nullify

    create_table :moderation_annotations, id: :uuid do |t|
      t.string :subject_type, null: false
      t.uuid :subject_id, null: false
      t.uuid :source_decision_id, null: false
      t.string :kind, null: false
      t.string :epistemic_grade
      t.string :nuance_codes, array: true, null: false, default: []
      t.text :summary, null: false
      t.string :attribution, null: false
      t.string :promotion_gate, null: false, default: "eligible_with_annotation"
      t.datetime :superseded_at
      t.timestamps

      t.index [ :subject_type, :subject_id ],
        where: "superseded_at IS NULL",
        name: "idx_moderation_annotations_active_subject"
    end
    add_foreign_key :moderation_annotations, :moderation_decisions, column: :source_decision_id, on_delete: :restrict

    create_table :moderation_signals, id: :uuid do |t|
      t.string :actor_type, null: false
      t.uuid :actor_id, null: false
      t.string :actor_kind, null: false, default: "human"
      t.string :role, null: false
      t.string :signal_kind, null: false
      t.string :severity, null: false, default: "none"
      t.string :nuance_codes, array: true, null: false, default: []
      t.string :subject_type, null: false
      t.uuid :subject_id, null: false
      t.string :subject_category, null: false
      t.uuid :decision_id
      t.uuid :reversal_of_signal_id
      t.string :idempotency_key, null: false
      t.datetime :occurred_at, null: false
      t.datetime :transported_at
      t.datetime :created_at, null: false

      t.index [ :idempotency_key ], unique: true, name: "idx_moderation_signals_idempotency"
      t.index [ :actor_type, :actor_id, :role, :occurred_at ], name: "idx_moderation_signals_actor_role_time"
      t.index [ :transported_at ], where: "transported_at IS NULL", name: "idx_moderation_signals_untransported"
    end
    add_foreign_key :moderation_signals, :moderation_decisions, column: :decision_id, on_delete: :nullify
    add_foreign_key :moderation_signals, :moderation_signals, column: :reversal_of_signal_id, on_delete: :nullify
  end
end
