# frozen_string_literal: true

require "rails_helper"
require Rails.root.join("db/migrate/20261214140000_move_voter_roles_to_mixing_board")

RSpec.describe MoveVoterRolesToMixingBoard do
  it "keeps the staff roles on distinct UUIDv7 assignments and leaves ordinary voters unassigned" do
    create(:voter)
    moderator = create(:moderator_voter)
    reviewer = create(:reviewer_voter)

    ActiveRecord::Migration.suppress_messages do
      migration = described_class.new
      migration.down
      migration.up
    end

    assignments = MixingBoard::RoleAssignment.active.in_domain(:ascent)
    expect(assignments.pluck(:actor_id, :role)).to match_array([ [ moderator.id, "moderator" ], [ reviewer.id, "reviewer" ] ])
    expect(assignments.ids.map { |id| id[14] }).to eq(%w[7 7])
  end
end
