require "rails_helper"

RSpec.describe "ShoutOuts funding modes and validations" do
  let(:voter) { create(:voter) }
  let(:citizen) { create(:citizen, first_name: "Maya", last_name: "Lin") }

  def stub_funding_adapter
    Class.new do
      class << self
        attr_accessor :calls
      end
      self.calls = []

      def self.reserve_bid?(_payment_method, _bid_cents)
        true
      end

      def self.apply!(account:, source:, kind:, available_delta:, reserved_delta: 0)
        calls << { account: account, source: source, kind: kind, available_delta: available_delta, reserved_delta: reserved_delta }
      end
    end
  end

  around do |example|
    previous_mode = ShoutOuts.funding_mode
    previous_adapter = ShoutOuts.funding_adapter
    example.run
  ensure
    ShoutOuts.funding_mode = previous_mode
    ShoutOuts.funding_adapter = previous_adapter
  end

  describe "unfunded mode" do
    before do
      ShoutOuts.funding_mode = :unfunded
      ShoutOuts.funding_adapter = nil
    end

    it "submits a draft as a free shout-out without calling a funding adapter" do
      draft = ShoutOutDraft.create!(author: voter, target: citizen, message: "Thank you for showing up!")

      post = ShoutOutSubmission.call(draft: draft, revision: draft.lock_version)

      expect(post).to be_persisted
      expect(post.funding_status).to eq("free")
      expect(post.bid_cents).to eq(0)
      expect(post.payment_method).to be_nil
      expect(post).to be_free
      expect(post).not_to be_live
    end

    it "becomes live when approved and settles reject/hide without a funding adapter" do
      draft = ShoutOutDraft.create!(author: voter, target: citizen, message: "Community hero!")
      post = ShoutOutSubmission.call(draft: draft, revision: draft.lock_version)

      post.settle_review!("approve")
      post.update!(moderation_status: "approved")
      expect(post).to be_live
      expect(ShoutOut.live).to include(post)

      expect { post.settle_review!("hide") }.not_to raise_error
      post.update!(moderation_status: "hidden")
      expect(post).not_to be_live
    end

    it "rejects positive bids in unfunded mode" do
      post = ShoutOut.new(created_by: voter, target: citizen, message: "Test", draft_revision: 0, bid_cents: 500, payment_method: "credit", funding_status: "unfunded")

      expect(post).not_to be_valid
      expect(post.errors[:bid_cents]).to include("must be 0 in unfunded mode")
    end
  end

  describe "hybrid mode" do
    let(:adapter) { stub_funding_adapter }

    before do
      ShoutOuts.funding_mode = :hybrid
      ShoutOuts.funding_adapter = -> { adapter }
    end

    it "allows unfunded and funded shout-outs to coexist in ShoutOutFeed.ranked" do
      free_draft = ShoutOutDraft.create!(author: voter, target: citizen, message: "Free appreciation")
      free_post = ShoutOutSubmission.call(draft: free_draft, revision: free_draft.lock_version, bid_cents: 0)
      free_post.settle_review!("approve")
      free_post.update!(moderation_status: "approved")

      funded_draft = ShoutOutDraft.create!(author: voter, target: citizen, message: "Boosted appreciation")
      funded_post = ShoutOutSubmission.call(draft: funded_draft, revision: funded_draft.lock_version, bid_cents: 500, payment_method: "credit")
      funded_post.settle_review!("approve")
      funded_post.update!(moderation_status: "approved")

      expect(adapter.calls.map { |c| c[:kind] }).to eq(%w[reserve capture])
      ranked = ShoutOutFeed.ranked(ShoutOut.live, seed: "hybrid-seed").to_a
      expect(ranked).to contain_exactly(free_post, funded_post)
    end
  end

  describe "funded mode" do
    before do
      ShoutOuts.funding_mode = :funded
    end

    it "rejects zero-cent bids" do
      post = ShoutOut.new(created_by: voter, target: citizen, message: "Test", draft_revision: 0, bid_cents: 0, funding_status: "free")

      expect(post).not_to be_valid
      expect(post.errors[:bid_cents]).to include("must be greater than 0")
    end
  end

  describe "Rails validations replacing database check constraints" do
    it "validates blast and boom styles" do
      draft = ShoutOutDraft.new(author: voter, target: citizen, message: "Hello", blast: "unknown", boom: "shake")

      expect(draft).not_to be_valid
      expect(draft.errors[:blast]).to be_present
      expect(draft.errors[:boom]).to be_present
    end

    it "requires ShoutOutTarget to belong to exactly one owner" do
      draft = ShoutOutDraft.create!(author: voter, target: citizen, message: "Hello")
      post = ShoutOutSubmission.call(draft: draft, revision: draft.lock_version)

      orphan = ShoutOutTarget.new(target: citizen, position: 0)
      both = ShoutOutTarget.new(shout_out: post, shout_out_draft: draft, target: citizen, position: 1)

      expect(orphan).not_to be_valid
      expect(both).not_to be_valid
    end

    it "requires ShoutOutReport resolution and resolved_at to be paired" do
      draft = ShoutOutDraft.create!(author: voter, target: citizen, message: "Hello")
      post = ShoutOutSubmission.call(draft: draft, revision: draft.lock_version)

      missing_time = ShoutOutReport.new(shout_out: post, reporter: voter, reason: "Spam", resolution: "kept_live")
      invalid_resolution = ShoutOutReport.new(shout_out: post, reporter: voter, reason: "Spam", resolution: "bogus", resolved_at: Time.current)

      expect(missing_time).not_to be_valid
      expect(invalid_resolution).not_to be_valid
    end

    it "keeps ShoutOutBoost returned_cents within amount_cents" do
      draft = ShoutOutDraft.create!(author: voter, target: citizen, message: "Hello")
      post = ShoutOutSubmission.call(draft: draft, revision: draft.lock_version)
      boost = ShoutOutBoost.new(shout_out: post, booster: voter, amount_cents: 100, returned_cents: 200, request_key: "k1")

      expect(boost).not_to be_valid
      expect(boost.errors[:returned_cents]).to be_present
    end
  end
end
