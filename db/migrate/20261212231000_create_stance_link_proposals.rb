class CreateStanceLinkProposals < ActiveRecord::Migration[8.1]
  def change
    create_table :stance_link_proposals, id: :uuid do |t|
      t.references :voter, type: :uuid, null: false, foreign_key: true
      t.jsonb :original, null: false
      t.text :proposed_links, null: false
      t.string :moderation_status, default: "pending", null: false
      t.timestamps
      t.index [ :moderation_status, :created_at ]
    end
  end
end
