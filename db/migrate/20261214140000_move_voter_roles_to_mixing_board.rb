# frozen_string_literal: true

class MoveVoterRolesToMixingBoard < ActiveRecord::Migration[8.1]
  def up
    create_table :moderation_role_assignments, id: :uuid do |t|
      t.string :actor_type, null: false
      t.uuid :actor_id, null: false
      t.string :domain, null: false
      t.string :role, null: false

      t.string :assigned_by_type
      t.uuid :assigned_by_id
      t.text :reason

      t.string :revoked_by_type
      t.uuid :revoked_by_id
      t.datetime :revoked_at

      t.timestamps

      t.index [ :actor_type, :actor_id, :domain ],
        unique: true,
        where: "revoked_at IS NULL",
        name: "idx_moderation_role_assignments_one_active_per_domain"
      t.index [ :domain, :role ], where: "revoked_at IS NULL", name: "idx_moderation_role_assignments_active_roles"
    end

    select_rows("SELECT id, role FROM voters WHERE role IS NOT NULL").each do |voter_id, role|
      execute <<~SQL
        INSERT INTO moderation_role_assignments (id, actor_type, actor_id, domain, role, reason, created_at, updated_at)
        VALUES (#{quote(SecureRandom.uuid_v7)}, 'Voter', #{quote(voter_id)}, 'ascent', #{quote(role)},
          'Moved from voters.role', NOW(), NOW())
      SQL
    end

    remove_column :voters, :role
  end

  def down
    add_column :voters, :role, :string
    add_index :voters, :role
    execute <<~SQL
      UPDATE voters SET role = assignments.role
      FROM moderation_role_assignments assignments
      WHERE assignments.actor_type = 'Voter' AND assignments.actor_id = voters.id
        AND assignments.domain = 'ascent' AND assignments.revoked_at IS NULL
    SQL
    drop_table :moderation_role_assignments
  end
end
