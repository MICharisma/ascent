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
    expect(TierLists::List.visible_to(nil)).not_to include(list)
    get tier_lists.list_path(list)
    expect(response).to have_http_status(:not_found)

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

  it "takes a suggestion for someone else's slate through its owner to review" do
    slate = TierLists::List.create!(name: "School board picks", owner: voter, privacy: :published)
    neighbor = create(:voter, username: "maple_street", first_name: "Dana", last_name: "Whitfield")

    sign_in neighbor
    get tier_lists.list_path(slate)
    expect(response.body).to include("+ Suggest an item")
    get tier_lists.new_list_suggestion_path(slate)
    expect(response.parsed_body.at_css("input[name='suggestion[designation]']")).to be_present
    post tier_lists.list_suggestions_path(slate), params: { suggestion: { designation: "District 4 seat" } }
    expect(response).to redirect_to(tier_lists.list_path(slate))
    sign_out neighbor

    sign_in voter
    get tier_lists.list_path(slate)
    inbox = response.parsed_body.at_css("#tier-suggestions").text
    expect(inbox).to include("District 4 seat", "from @maple_street")
    expect(inbox).not_to include("Dana", "Whitfield", neighbor.email)
    patch tier_lists.accept_suggestion_path(slate.suggestions.sole)
    expect(response).to have_http_status(:see_other)

    item = slate.listed_items.sole
    expect(item).to have_attributes(designation: "District 4 seat", privacy: "unreviewed")
    expect(MixingBoard::Queue.call(actor: moderator)).to include(item)
  end

  it "removes a withdrawn source from slate pages and previews" do
    influencer = create(:voter, public_influencer: true)
    influencer.invites.create!(invitee: create(:voter))
    slate = TierLists::List.create!(name: "District leaders", owner: voter, privacy: :published)
    slate.listed_items.create!(content: influencer, designation: "District spokesperson", privacy: :published)
    get tier_lists.list_path(slate)
    expect(response.body).to include("District spokesperson")
    influencer.update!(public_influencer: false)
    [tier_lists.list_path(slate), tier_lists.lists_path].each do |path|
      get path
      expect(response).to have_http_status(:ok)
      expect(response.body).not_to include("District spokesperson")
    end
  end

  it "keeps drafts outside direct moderator access" do
    slate = TierLists::List.create!(name: "Private deliberations", owner: voter, privacy: :draft)
    sign_in create(:moderator_voter)
    get moderation_item_path(subject_type: "TierLists::List", id: slate.id)
    expect(response).to have_http_status(:not_found)
    get tier_lists.list_path(slate)
    expect(response).to have_http_status(:not_found)
  end

  it "requires live source content when adding to a slate" do
    draft = ShoutOutDraft.create!(author: create(:voter), targets: [ create(:citizen, fictional: false) ], message: "Awaiting review", blast: "plain", boom: "still")
    post_record = ShoutOutSubmission.call(draft: draft, revision: draft.lock_version)
    slate = TierLists::List.create!(name: "Town halls", owner: voter)
    sign_in voter
    post "/slates/builder/items", params: { list_id: slate.id, content_type: "ShoutOut", content_id: post_record.id }, as: :json
    expect(response).to have_http_status(:not_found)
    expect(slate.listed_items).to be_empty
  end

  it "links Ascent's navigation from a slate to Ascent's own pages" do
    slate = TierLists::List.create!(name: "Housing picks", owner: voter, privacy: :published)

    get tier_lists.list_path(slate)

    nav_hrefs = response.parsed_body.css("a.nav-link").map { it["href"] }
    expect(nav_hrefs).to include("/approaches", "/feed")
    expect(nav_hrefs.grep(%r{\A/slates/})).to be_empty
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
      influencer.invites.create!(invitee: create(:voter))
      video = create(:communication, title: "Debate closing statement", url: "https://www.youtube.com/watch?v=dQw4w9WgXcQ")
      slate = TierLists.generate(owner: owner, items_per_list: 1, item_classes: %w[Communication], name: "Debate moments")
      item = slate.listed_items.create!(content: influencer, designation: "Marisol Vega", privacy: :published)

      get tier_lists.list_path(slate)

      page = response.parsed_body
      expect(page.at_css(".tier-embed iframe")["src"]).to eq(video.embed_url)
      expect(page.at_css("#listed_item_#{item.id} a.tier-entity-link")["href"]).to eq("/influencers/#{influencer.invite_token}")
    end
  end

  describe "the shelf of what a slate's owner has saved, favorited or followed" do
    let(:owner) { create(:voter) }
    let(:slate) { TierLists::List.create!(name: "Housing picks", owner: owner, privacy: :published) }
    let(:state) { create(:state, name: "New York", code: "NY") }
    let(:policy) { create(:policy, title: "Inclusionary Zoning Ordinance") }
    let(:office) { create(:office) }

    before do
      create(:engagement, actor: owner, engageable: policy, kind: :bookmark)
      create(:engagement, actor: owner, engageable: state, kind: :follow)
      create(:engagement, actor: owner, engageable: office, kind: :follow)
    end

    def tib_labels
      response.parsed_body.css(".tier-shelf .tier-tib").map { it["aria-label"] }
    end

    it "offers the owner a tib for each record a slate can list, with a filter per kind" do
      sign_in owner
      get tier_lists.list_path(slate)

      expect(tib_labels).to contain_exactly("Add Inclusionary Zoning Ordinance", "Add New York")
      expect(response.parsed_body.css(".tier-shelf-filter").map(&:text)).to eq(%w[All Saved Following])
    end

    it "marks a record already on the slate as added" do
      slate.listed_items.create!(content: state, designation: "New York", privacy: :published)
      sign_in owner
      get tier_lists.list_path(slate)

      added = response.parsed_body.at_css(".tier-tib.is-added")
      expect(added["aria-label"]).to eq("New York, already in this slate")
      expect(added.key?("disabled")).to be(true)
    end

    it "shows no shelf to anyone else" do
      visitor = create(:voter)
      create(:engagement, actor: visitor, engageable: policy, kind: :bookmark)
      sign_in visitor
      get tier_lists.list_path(slate)

      expect(response.parsed_body.at_css(".tier-shelf")).to be_nil
    end

    it "adds a video by click so it plays in the slate" do
      video = create(:communication, title: "Debate closing statement", url: "https://www.youtube.com/watch?v=dQw4w9WgXcQ")
      sign_in owner

      post tier_lists.items_builder_path, params: { list_id: slate.id, content_type: "Communication", content_id: video.id }, as: :json

      expect(response).to have_http_status(:created)
      expect(slate.listed_items.find_by!(content: video).embed_url).to eq(video.embed_url)
    end
  end

  describe "the slate builder tray" do
    let(:policy) { create(:policy, title: "Inclusionary Zoning Ordinance") }
    let(:slate) { TierLists::List.create!(name: "Housing picks", owner: voter, privacy: :published, mode: :ordered) }

    def tray
      response.parsed_body.at_css("#tier-builder-root")
    end

    it "rides along on Ascent's pages for a signed-in voter, with rows a slate can hold ready to drag" do
      policy
      sign_in voter
      get policies_path

      expect(tray["data-tier-builder-url-value"]).to eq(tier_lists.builder_path)
      row = response.parsed_body.at_css("##{ActionView::RecordIdentifier.dom_id(policy, :list_item)}")
      expect(row["data-tier-listable-type"]).to eq("Policy")
      expect(row["data-tier-listable-label"]).to eq("Inclusionary Zoning Ordinance")
    end

    it "stays off the page for a visitor who isn't signed in" do
      policy
      get policies_path

      expect(tray).to be_nil
      expect(response.parsed_body.at_css("[data-tier-listable-type]")).to be_nil
    end

    it "reorders a slate and keeps a note written in the tray" do
      state = create(:state, name: "New York", code: "NY")
      first = slate.listed_items.create!(content: policy, designation: policy.title, privacy: :published)
      second = slate.listed_items.create!(content: state, designation: "New York", privacy: :published)
      sign_in voter

      patch tier_lists.reorder_builder_path, params: { list_id: slate.id, item_ids: [ second.id, first.id ] }, as: :json
      expect(response.parsed_body.dig("active_list", "items").map { it["designation"] }).to eq([ "New York", "Inclusionary Zoning Ordinance" ])

      patch tier_lists.item_builder_path(first), params: { list_id: slate.id, expression: "Passed 7-2 in March" }, as: :json
      expect(first.reload.expression).to eq("Passed 7-2 in March")
    end

    context "when Ascent names slates" do
      let(:suggester) do
        Class.new do
          def suggest_new(owner:) = "#{owner.first_name}'s picks"
          def rename(list) = "#{list.listed_items.first.designation} and more"
        end.new
      end

      around do |example|
        TierLists.name_suggester = suggester
        example.run
      ensure
        TierLists.name_suggester = nil
      end

      it "suggests a name for a new slate and renames one from what it holds" do
        slate.listed_items.create!(content: policy, designation: policy.title, privacy: :published)
        sign_in voter

        get tier_lists.builder_path, as: :json
        expect(response.parsed_body).to include("name_suggestion" => "#{voter.first_name}'s picks", "can_rename" => true)

        post tier_lists.rename_builder_path, params: { list_id: slate.id }, as: :json
        expect(slate.reload.name).to eq("Inclusionary Zoning Ordinance and more")

        post tier_lists.lists_builder_path, params: { name: "" }, as: :json
        expect(TierLists::List.owned_by(voter).pluck(:name)).to include("#{voter.first_name}'s picks")
      end

      it "keeps renaming to itself for a voter who turned AI off" do
        LoudSpeakingModule.configure { it.preference = ->(actor:, **) { actor == voter ? :off : nil } }
        sign_in voter

        get tier_lists.builder_path, as: :json
        expect(response.parsed_body).to include("can_rename" => false, "name_suggestion" => "#{voter.first_name}'s picks")

        post tier_lists.rename_builder_path, params: { list_id: slate.id }, as: :json
        expect(response).to have_http_status(:not_found)
        expect(slate.reload.name).to eq("Housing picks")
      ensure
        LoudSpeakingModule.configuration.preference = nil
      end
    end

    it "offers no renaming when Ascent names nothing" do
      sign_in voter

      post tier_lists.rename_builder_path, params: { list_id: slate.id }, as: :json
      expect(response).to have_http_status(:not_found)
      expect(slate.reload.name).to eq("Housing picks")
    end
  end
end
