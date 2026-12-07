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

    expect(TierLists.default_item_classes).to include(*expected.keys)
    expected.each do |klass_name, record|
      source = TierLists.content_source_for(klass_name)
      expect(source).to be_present, "expected content source for #{klass_name}"
      expect(source.fetch(scope: {})).to include(record)
      expect(source.designation_for(record)).to be_present
    end
  end

  describe "the models added to the slate catalog" do
    def publish_mountain(voter)
      race = create(:race, :active)
      candidacy = create(:candidacy, race: race)
      mountain = Mountain.new(voter: voter, race: race)
      mountain.publish!(ratings: { candidacy.id => 360 }, baseline: 280)
      mountain.share!
    end

    def live_shout_out(author)
      draft = ShoutOutDraft.create!(author: author, targets: [ create(:citizen, fictional: false) ], message: "Thanks for the town hall!", blast: "plain", boom: "still")
      ShoutOutSubmission.call(draft: draft, revision: draft.lock_version).tap { it.update!(moderation_status: "approved") }
    end

    it "offers each of them, named for a slate" do
      influencer = create(:voter, first_name: "Marisol", last_name: "Vega", public_influencer: true)
      influencer.invites.create!(invitee: create(:voter))

      expected = {
        "Candidacy" => create(:candidacy),
        "Policy" => create(:policy),
        "Communication" => create(:communication),
        "PublicMountain" => publish_mountain(create(:voter)),
        "Voter" => influencer,
        "Municipality" => create(:municipality),
        "TierLists::List" => TierLists::List.create!(name: "Best school board candidates", owner: create(:voter), privacy: :published),
        "ShoutOut" => live_shout_out(create(:voter)),
        "Election" => create(:election),
        "Channel" => create(:channel, review_status: "approved"),
        "State" => create(:state)
      }

      expect(TierLists.default_item_classes).to include(*expected.keys)
      expected.each do |klass_name, record|
        source = TierLists.content_source_for(klass_name)
        expect(source.fetch(scope: {})).to include(record), "expected #{klass_name} to offer #{record.inspect}"
        expect(source.designation_for(record)).to be_present
      end
      expect(TierLists.content_source_for("Voter").designation_for(influencer)).to eq("Marisol Vega")
    end

    it "leaves out what visitors can't see elsewhere" do
      uninfluential = create(:voter, public_influencer: true)
      hidden_influencer = create(:voter, public_influencer: true, profile_hidden: true)
      hidden_influencer.invites.create!(invitee: create(:voter))
      unshown = {
        "Voter" => [ uninfluential, hidden_influencer ],
        "PublicMountain" => [ publish_mountain(create(:voter, profile_hidden: true)) ],
        "TierLists::List" => [ TierLists::List.create!(name: "Draft picks", owner: create(:voter), privacy: :draft) ],
        "ShoutOut" => [ ShoutOutSubmission.call(draft: ShoutOutDraft.create!(author: create(:voter), targets: [ create(:citizen, fictional: false) ], message: "Pending review", blast: "plain", boom: "still"), revision: 0) ],
        "Election" => [ create(:election, :mock), create(:election, :historical) ],
        "Channel" => [ create(:channel, review_status: "pending") ],
        "Candidacy" => [ create(:candidacy, :withdrawn) ],
        "Communication" => [ create(:communication, availability: "removed") ]
      }

      unshown.each do |klass_name, records|
        expect(TierLists.content_source_for(klass_name).fetch(scope: {})).not_to include(*records), "expected #{klass_name} to leave out #{records.inspect}"
      end
    end

    it "plays a video communication in the slate and links an influencer to their page" do
      owner = create(:voter)
      influencer = create(:voter, first_name: "Marisol", last_name: "Vega", public_influencer: true)
      video = create(:communication, title: "Debate closing statement", url: "https://www.youtube.com/watch?v=dQw4w9WgXcQ")
      slate = TierLists.generate(owner: owner, items_per_list: 1, item_classes: %w[Communication], name: "Debate moments")
      item = slate.listed_items.create!(content: influencer, designation: "Marisol Vega", privacy: :published)

      get tier_lists.list_path(slate)

      page = response.parsed_body
      expect(page.at_css(".tier-embed iframe")["src"]).to eq(video.embed_url)
      expect(page.at_css("#listed_item_#{item.id} a.tier-entity-link")["href"]).to eq("/influencers/#{influencer.invite_token}")
    end
  end
end
