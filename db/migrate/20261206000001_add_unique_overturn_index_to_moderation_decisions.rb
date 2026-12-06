# frozen_string_literal: true

class AddUniqueOverturnIndexToModerationDecisions < ActiveRecord::Migration[8.1]
  def change
    add_index :moderation_decisions,
      :supersedes_decision_id,
      unique: true,
      where: "action = 'overturn' AND supersedes_decision_id IS NOT NULL",
      name: "idx_moderation_decisions_unique_overturn_per_target",
      if_not_exists: true
  end
end
