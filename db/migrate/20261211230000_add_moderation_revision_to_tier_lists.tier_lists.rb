# frozen_string_literal: true

# This migration comes from tier_lists (originally 20261211230000)
class AddModerationRevisionToTierLists < ActiveRecord::Migration[8.1]
  def change
    add_column :lists, :moderation_revision, :integer, default: 1, null: false
    add_column :listed_items, :moderation_revision, :integer, default: 1, null: false
  end
end
