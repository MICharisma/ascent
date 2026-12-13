class CreateWireResearchProposals < ActiveRecord::Migration[8.1]
  def change
    create_table :wire_research_proposals, id: :uuid do |t|
      t.references :voter, type: :uuid, null: false, foreign_key: true
      t.string :wire_id, :wire_grant_id, :request_id, null: false
      t.string :wire_label
      t.jsonb :submission, :targets, null: false
      t.jsonb :publication
      t.string :moderation_status, default: "pending", null: false
      t.timestamps
      t.index [ :voter_id, :wire_id, :request_id ], unique: true
      t.index [ :moderation_status, :created_at ]
    end
    add_column :stance_evidences, :interpretation, :text
  end
end
