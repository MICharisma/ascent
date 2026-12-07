class AddModerationStatusToVoterContent < ActiveRecord::Migration[8.1]
  def change
    %i[voter_statements voter_links].each do |table|
      add_column table, :moderation_status, :string, default: "approved", null: false
      add_column table, :moderation_revision, :integer, default: 1, null: false
    end
  end
end
