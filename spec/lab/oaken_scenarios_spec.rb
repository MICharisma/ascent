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

  describe "cases/adversarial", type: :request do
    before { load_oaken_scenario "cases/adversarial", seed: 88_002 }

    let(:steward) { Voter.find_by!(email: "lab.steward@example.test") }
    let(:resident) { Voter.find_by!(email: "lab.voter1@example.test") }
    let(:hostile_messages) { Ascent::Lab::Corpus::HOSTILE_SHOUT_OUTS.values }

    it "fills the moderation queue with hostile work, some of it overdue" do
      queue = MixingBoard::Queue.call(actor: steward)
      expect(queue.grep(ShoutOut).size).to be >= 6
      expect(queue.grep(Channel).size).to eq(2)
      expect(queue.grep(TierLists::List).size).to eq(2)
      expect(ShoutOut.where(moderation_status: "pending").where(created_at: ...48.hours.ago)).to exist
    end

    it "leaves open reports and an escalation for the admins" do
      expect(MixingBoard::Report.open.count).to eq(4)
      expect(MixingBoard::Escalation.open.count).to eq(1)
    end

    it "keeps pending posts off the public feed" do
      get feed_path
      expect(response.parsed_body.text).not_to include(*hostile_messages.map { it.first(30) })
    end

    it "shows hostile statements, links and queued posts as text, not markup" do
      influencer = Voter.find_by!(username: "camillus_insider")
      influencer.voter_links.each { it.update!(moderation_status: "approved") }
      influencer.voter_statements.each { it.update!(moderation_status: "approved") }
      get influencer_path(influencer.invite_token)
      expect(response.body).not_to include("<img src=x")
      expect(response.parsed_body.text).to include("<img src=x onerror")

      sign_in steward
      get moderation_queue_path
      expect(response.body).not_to include("<script>fetch(")
    end

    it "hides a hidden profile and a secret slate from other voters" do
      sign_in resident
      expect(Voter.visible_to(resident)).not_to include(Voter.find_by!(username: "msz_private"))

      get tier_lists.lists_path
      expect(response.parsed_body.text).not_to include("Secret opposition file")
    end

    it "keeps direction controls and word splitters out of what voters wrote" do
      hidden = /[\u200B\u202A-\u202E\u2060\u2066-\u2069\uFEFF]/
      written = ShoutOut.pluck(:message) + Voter.pluck(:display_name).compact + VoterStatement.pluck(:body)
      expect(written.grep(hidden)).to be_empty
    end
  end

  describe "cases/layout_stress" do
    before { load_oaken_scenario "cases/layout_stress", seed: 99_003 }

    let(:people) { Voter.where("email LIKE 'lab.layout%@example.test'") }

    it "seeds names from one letter to the display-name limit, in several scripts" do
      names = people.pluck(:display_name)
      expect(names).to include("Q", "欧阳娜娜", "عبد الرحمن الحسيني")
      expect(names.map(&:length).max).to be >= 55
    end

    it "publishes slates with none, one and more than 25 items" do
      sizes = TierLists::List.where(owner: people).published.map { it.listed_items.published.count }
      expect(sizes).to contain_exactly(0, 1, be >= 25)
    end

    it "fills a mock race with 26 candidates under a long office title" do
      race = Race.joins(office: :position).find_by!(positions: { title: Ascent::Lab::Corpus::LONG_RACE_TITLE })
      expect(race.candidacies.count).to eq(26)
      expect(VoterRaceBaseline.where(race: race).count).to eq(3)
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
