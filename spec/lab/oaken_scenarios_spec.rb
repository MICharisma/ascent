# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Lab scenarios", :oaken do
  describe "cases/happy_path" do
    before { load_oaken_scenario "cases/happy_path", seed: 77_001 }

    let(:steward) { Voter.find_by!(email: "lab.steward@example.test") }
    let(:residents) { Voter.where("email LIKE 'lab.voter%@example.test'").order(:email) }

    it "leaves nothing waiting for a moderator" do
      expect(MixingBoard::Queue.call(actor: steward)).to be_empty
    end

    it "gives each resident a home, saved mountains and a filled-in profile" do
      expect(residents.size).to eq(3)
      residents.each do |voter|
        expect(voter.current_residences).to be_present
        expect(voter.voter_race_baselines).to be_present
        expect(voter.voter_statements).to be_present
      end
      expect(residents.first.mountain_drafts).to be_present
    end

    it "publishes approved shout-outs and slates" do
      expect(ShoutOut.where(created_by: residents).pluck(:moderation_status).uniq).to eq([ "approved" ])
      expect(TierLists::List.where(owner: residents).pluck(:privacy).uniq).to eq([ "published" ])
      expect(TierLists::ListedItem.where(list: TierLists::List.where(owner: residents)).pluck(:privacy).uniq).to eq([ "published" ])
    end
  end

  describe Ascent::Lab::Corpus do
    it "gives the same cast and copy for a seed and a different cast for another seed" do
      expect(described_class.new(seed: 101).person(0)).to eq(described_class.new(seed: 101).person(0))
      expect(Array.new(4) { described_class.new(seed: 101).person(it) })
        .not_to eq(Array.new(4) { described_class.new(seed: 202).person(it) })
    end
  end

  describe Ascent::Lab::Manager do
    subject(:manager) { described_class.new(root: Rails.root, io: StringIO.new) }

    it "accepts only ascent_lab_* names as targets" do
      [ described_class::DEFAULT_DEV_DB, described_class::TEST_DB, described_class::TEMPLATE_DB, "postgres",
        "ascent_lab_happy; DROP DATABASE ascent_development" ].each do |name|
        expect { manager.validate_lab_db_name!(name) }.to raise_error(described_class::SafetyError), name
      end
      expect(manager.validate_lab_db_name!("ascent_lab_happy_path")).to eq("ascent_lab_happy_path")
    end
  end
end
