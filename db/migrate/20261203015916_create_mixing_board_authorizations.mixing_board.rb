# frozen_string_literal: true

# This migration comes from mixing_board (originally 20261202000001)
class CreateMixingBoardAuthorizations < ActiveRecord::Migration[8.1]
  def change
    create_table :moderation_authorizations, id: :uuid do |t|
      t.string :actor_type, null: false
      t.uuid :actor_id, null: false
      t.string :actor_kind, null: false, default: "human"
      t.string :status, null: false, default: "pending"
      t.string :capabilities, array: true, null: false, default: []
      t.jsonb :scope, null: false, default: {}

      t.string :nominated_by_type
      t.uuid :nominated_by_id
      t.datetime :nominated_at
      t.text :nomination_reason

      t.string :decided_by_type
      t.uuid :decided_by_id
      t.datetime :decided_at
      t.text :decision_reason

      t.datetime :starts_at
      t.datetime :expires_at

      t.string :revoked_by_type
      t.uuid :revoked_by_id
      t.datetime :revoked_at
      t.text :revocation_reason

      t.integer :lock_version, null: false, default: 0
      t.timestamps

      t.index [ :actor_type, :actor_id, :status ], name: "idx_moderation_authorizations_actor_status"
      t.index [ :actor_type, :actor_id ],
        unique: true,
        where: "status = 'pending'",
        name: "idx_moderation_authorizations_one_pending_per_actor"
      t.index [ :actor_type, :actor_id ],
        unique: true,
        where: "status = 'active'",
        name: "idx_moderation_authorizations_one_active_per_actor"
      t.index [ :status, :created_at ], name: "idx_moderation_authorizations_status_created"
    end
  end
end
