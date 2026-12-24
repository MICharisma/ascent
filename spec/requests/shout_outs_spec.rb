require "rails_helper"

RSpec.describe "ShoutOuts integration", type: :request do
  let(:voter) { create(:voter) }
  let!(:real_citizen) { create(:citizen, first_name: "Elena", last_name: "Rivera", fictional: false) }
  let!(:fictional_citizen) { create(:citizen, first_name: "Elena", last_name: "Mock", fictional: true) }
  let!(:issue) { create(:issue, title: "Elena Transit Corridor") }
  let!(:topic) { create(:topic, title: "Elena Valley Watershed") }
  let!(:stance) do
    candidacy = create(:candidacy, citizen: real_citizen)
    approach = create(:approach, title: "Elena Bus Rapid Transit")
    create(:stance, candidacy: candidacy, approach: approach)
  end

  it "opens the composer from the feed" do
    get feed_path

    button = response.parsed_body.at_css("a.shout-out-button")
    expect(button["aria-label"]).to eq("Give a Shout Out")
    expect(button["href"]).to eq(new_shout_out_draft_path)
  end

  it "starts a shout-out from a citizen's page and a topic's page, with each already chosen" do
    sign_in voter

    { citizen_path(real_citizen) => real_citizen.display_name, topic_path(topic) => topic.title }.each do |page, name|
      get page
      get response.parsed_body.at_css("a.shout-out-button")["href"]
      expect(response.parsed_body.at_css(".draft-selected").text).to include(name)
    end
  end

  it "has no button on the page of a citizen invented for a mock election" do
    get citizen_path(fictional_citizen)

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.at_css("a.shout-out-button")).to be_nil
  end

  describe "GET /feed/drafts/new" do
    it "offers Ascent's own blasts and booms" do
      sign_in voter
      get new_shout_out_draft_path

      expect(response.parsed_body.css(".blast-option .shout-out-message-text").map(&:text)).to eq([ "Plain", "Daybreak", "Trail sign", "Granite", "Baseline", "Broadside" ])
      expect(response.parsed_body.css(".boom-swatch").map(&:text)).to eq(%w[Still Trail Butterfly Contours])
    end

    it "redirects signed-out visitors to sign in" do
      get new_shout_out_draft_path
      expect(response).to redirect_to(new_voter_session_path)
    end
  end

  describe "GET /feed/drafts/targets" do
    it "returns matching real Citizens, Topics, Issues, and Stances while excluding fictional citizens" do
      sign_in voter

      get targets_shout_out_drafts_path, params: { q: "Elena" }

      expect(response).to have_http_status(:ok)
      body = response.parsed_body.text
      expect(body).to include("Citizens", "Topics", "Issues", "Stances")
      expect(body).to include(topic.title)
      expect(body).to include(real_citizen.display_name)
      expect(body).to include(issue.title)
      expect(body).to include(stance.name)
      expect(body).not_to include(fictional_citizen.display_name)
    end
  end

  describe "shouting out a topic" do
    it "files the topic as a target, labeled by its title, without taking a side" do
      sign_in voter

      post shout_out_drafts_path, params: {
        shout_out_draft: { target_keys: [ "Topic:#{topic.id}" ], message: "Worth learning about.", blast: "plain", boom: "still" }
      }

      draft = ShoutOutDraft.last
      expect(response).to redirect_to(edit_shout_out_draft_path(draft))
      expect(draft.target_links.map(&:target)).to eq([ topic ])
      expect(ShoutOuts::TargetHandler.for(topic).label).to eq("Elena Valley Watershed")

      get edit_shout_out_draft_path(draft)
      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.text).to include("Elena Valley Watershed")
    end
  end

  describe "composer, submission, feed, reactions, and reports in unfunded mode" do
    it "creates a draft, submits it unfunded, shows it on the feed after approval, and supports reactions and reports" do
      sign_in voter

      post shout_out_drafts_path, params: {
        shout_out_draft: {
          target_keys: [ "Citizen:#{real_citizen.id}" ],
          message: "Grateful for your leadership!",
          blast: "plain",
          boom: "still"
        }
      }

      draft = ShoutOutDraft.last
      expect(response).to redirect_to(edit_shout_out_draft_path(draft))

      get edit_shout_out_draft_path(draft)
      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.at_css("input[name='bid_cents']")).to be_nil

      post shout_outs_path, params: { draft_id: draft.id, draft_revision: draft.lock_version }
      shout_out = ShoutOut.last
      expect(response).to redirect_to(shout_out_path(shout_out))
      expect(shout_out.funding_status).to eq("free")
      expect(shout_out.bid_cents).to eq(0)

      shout_out.settle_review!("approve")
      shout_out.update!(moderation_status: "approved")

      get feed_path
      expect(response).to have_http_status(:ok)
      header = response.parsed_body.at_css("main > .shout-out-page-header")
      expect(header.at_css("a")["href"]).to eq(new_shout_out_draft_path)
      expect(response.parsed_body.text).to include("Grateful for your leadership!")

      put shout_out_shout_out_reaction_path(shout_out, "fire")
      expect(shout_out.shout_out_reactions.where(reactor: voter, kind: "fire")).to exist

      post shout_out_shout_out_reports_path(shout_out), params: { shout_out_report: { reason: "Off-topic", note: "Needs review" } }
      expect(response).to redirect_to(feed_path)
      expect(shout_out.moderation_reports.where(reporter: voter, reason: "Off-topic")).to exist
    end
  end
end
