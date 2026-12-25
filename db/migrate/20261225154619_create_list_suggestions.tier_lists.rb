# frozen_string_literal: true

# This migration comes from tier_lists (originally 20261225180000)
class CreateListSuggestions < ActiveRecord::Migration[8.1]
  def change
    add_column :lists, :suggestions_open, :boolean, default: true, null: false

    create_table :list_suggestions, id: :uuid do |t|
      t.references :list, null: false, foreign_key: true, type: :uuid
      t.references :listed_item, foreign_key: true, type: :uuid
      t.references :suggester, polymorphic: true, null: false, type: :uuid
      t.text :designation, null: false
      t.text :expression
      t.string :embed_url
      t.references :content, polymorphic: true, type: :uuid
      t.integer :status, default: 0, null: false
      t.datetime :decided_at

      t.timestamps
    end
  end
end
