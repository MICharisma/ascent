# frozen_string_literal: true

require "rails_helper"

RSpec.describe "TierLists integration in Ascent", type: :request do
  let(:voter) { create(:voter) }
  let(:moderator) { create(:voter, role: "moderator") }

  it "renders /slates with Slate branding and creates an unreviewed Slate" do
    get tier_lists.lists_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Slate")

    sign_in voter
    expect do
      post tier_lists.lists_path, params: {
        list: {
          name: "Progressive Civic Picks",
          description: "Key races and stances for November",
          privacy: "unreviewed"
        }
      }
    end.to change(TierLists::List, :count).by(1)

    list = TierLists::List.last
    expect(list.owner).to eq(voter)
    expect(list.privacy).to eq("unreviewed")
    expect(response).to redirect_to(tier_lists.list_path(list))

    # Moderators see the unreviewed Slate in /moderation and can approve it
    sign_out voter
    sign_in moderator
    expect(MixingBoard::Queue.call(actor: moderator)).to include(list)

    get "/moderation/TierLists::List/#{list.id}"
    expect(response).to have_http_status(:ok), -> {
      "expected 200, got #{response.status}: #{Nokogiri::HTML(response.body).css('h1, h2, .exception-message, #traces').text.squish.first(400)}"
    }
    expect(response.body).to include("View Slate")

    patch "/moderation/TierLists::List/#{list.id}",
      params: { decision: "approve", revision: 1, status: "unreviewed" }
    expect(list.reload.privacy).to eq("published")
  end

  it "creates a Slate whose name has underscores" do
    sign_in voter
    post tier_lists.lists_path, params: { list: { name: "Camillus_School_Board picks", privacy: "unreviewed" } }

    list = TierLists::List.find_by!(name: "Camillus_School_Board picks")
    expect(list.slug).to eq("camillus-school-board-picks")
    expect(response).to redirect_to(tier_lists.list_path(list))
  end

  it "registers all 8 targeted civic content sources" do
    citizen = create(:citizen, first_name: "Maya", last_name: "Lin", fictional: false)
    race = create(:race)
    topic = create(:topic)
    issue = create(:issue, topic: topic)
    approach = create(:approach, issue: issue)
    stance = create(:stance, approach: approach)
    org = create(:organization)
    party = Party.create!(name: "Forward Party", abbreviation: "FWD", state: create(:state))

    expected = {
      "Citizen" => citizen,
      "Race" => race,
      "Issue" => issue,
      "Stance" => stance,
      "Approach" => approach,
      "Topic" => topic,
      "Organization" => org,
      "Party" => Party.find(party.id)
    }

    expect(TierLists.default_item_classes).to match_array(expected.keys)
    expected.each do |klass_name, record|
      source = TierLists.content_source_for(klass_name)
      expect(source).to be_present, "expected content source for #{klass_name}"
      expect(source.fetch(scope: {})).to include(record)
      expect(source.designation_for(record)).to be_present
    end
  end
end
