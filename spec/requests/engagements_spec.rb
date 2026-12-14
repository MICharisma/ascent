require 'rails_helper'

# Visitors save, favorite, follow, and hide candidacies, races, issues, stances, and citizens.
# Each button toggles one Engagement, and the bar updates in place through a Turbo Stream.
RSpec.describe "Engagements", type: :request do
  let(:lansing_voter) { create(:voter, first_name: "Dana", last_name: "Okoro", email: "dana.okoro@example.com") }
  let(:flint_voter) { create(:voter, first_name: "Luis", last_name: "Ferreira", email: "luis.ferreira@example.com") }
  let!(:housing_issue) { create(:affordable_housing_issue) }
  let(:turbo_stream) { { "Accept" => "text/vnd.turbo-stream.html" } }

  def mark(record, kind, headers: turbo_stream)
    post "/saved", params: { engageable_type: record.class.name, engageable_id: record.id, kind: kind }, headers: headers
  end

  it "keeps resubmitted slates out of saved items and the builder shelf" do
    slate = TierLists::List.create!(owner: flint_voter, name: "Local races", privacy: :published)
    sign_in lansing_voter
    mark slate, :bookmark
    expect(response).to have_http_status(:ok)
    slate.update!(name: "New picks awaiting review")
    get "/saved"
    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include(slate.name)
    expect(TierLists.shelf_resolver.call(lansing_voter).values.flatten).not_to include(slate)
    mark slate, :favorite
    expect(response).to have_http_status(:not_found)
  end

  describe "marking a record" do
    it "asks a signed-out visitor to sign in instead of saving anything" do
      sign_in_path = new_voter_session_path
      mark housing_issue, :bookmark, headers: {}

      expect(response).to redirect_to(sign_in_path)
      expect(Engagements::Engagement.count).to eq(0)
    end

    it "saves the mark and replaces the record's action bar with the marked state" do
      sign_in lansing_voter

      mark housing_issue, :bookmark

      expect(lansing_voter.engagements.bookmark.where(engageable: housing_issue)).to exist
      expect(response.media_type).to eq("text/vnd.turbo-stream.html")
      fragment = Nokogiri::HTML.fragment(response.body)
      expect(fragment.at_css("turbo-stream[action='replace'][target='saved_bookmark_issue_#{housing_issue.id}']")).to be_present
      stream = fragment.at_css("turbo-stream[action='replace'][targets]")
      expect(stream["targets"]).to eq("[id='action_bar_issue_#{housing_issue.id}'], [data-engagement-bar='action_bar_issue_#{housing_issue.id}']")
      expect(response.body).to match(%r{aria-pressed="true"[^>]*><svg[^>]*icon-bookmark-check.*?</svg><span class="action-label">Saved</span>})
    end

    it "keeps one mark of each kind however many times the button is pressed" do
      sign_in lansing_voter

      2.times { mark housing_issue, :favorite }

      expect(lansing_voter.engagements.favorite.count).to eq(1)
    end

    it "goes back to the page without JavaScript" do
      sign_in lansing_voter
      return_to = issues_url

      mark housing_issue, :follow, headers: { "HTTP_REFERER" => return_to }

      expect(response).to redirect_to(return_to)
    end

    it "refuses records visitors cannot engage with and unknown kinds" do
      sign_in lansing_voter

      post "/saved", params: { engageable_type: "County", engageable_id: create(:county).id, kind: "bookmark" }, headers: turbo_stream
      expect(response).to have_http_status(:not_found)

      mark housing_issue, :endorse
      expect(response).to have_http_status(:unprocessable_content)
      expect(Engagements::Engagement.count).to eq(0)
    end

    it "offers each kind of record only the buttons configured for it" do
      office = create(:state_office)
      sign_in lansing_voter

      get office_path(office)
      expect(response.parsed_body.css("nav.action-bar .action-label").map(&:text)).to eq(%w[Follow Share])

      mark office, :favorite
      expect(response).to have_http_status(:unprocessable_content)

      mark office, :follow
      expect(lansing_voter.engagements.follow.where(engageable: office)).to exist
    end

    it "offers an approach every kind of mark" do
      approach = create(:approach, :affordable_housing_program)
      sign_in lansing_voter

      get approach_path(approach)
      expect(response.parsed_body.css("nav.action-bar .action-label").map(&:text)).to eq(%w[Save Favorite Follow Hide Share])

      %i[bookmark favorite follow hide].each do |kind|
        mark approach, kind
        expect(lansing_voter.engagements.where(engageable: approach, kind: kind)).to exist
      end
    end

    it "lets voters follow an influencer, whose own saved marks stay theirs" do
      sign_in lansing_voter

      mark flint_voter, :follow

      expect(flint_voter.received_engagements.follow.pluck(:actor_id)).to eq([ lansing_voter.id ])
      expect(flint_voter.engagements).to be_empty
      expect(lansing_voter.engagements.follow.where(engageable: flint_voter)).to exist
    end
  end

  describe "the compact button on index rows" do
    it "gives each row of a list the kinds its model offers" do
      office = create(:state_office)
      sign_in lansing_voter

      get offices_path

      row = response.parsed_body.at_css("#list_item_office_#{office.id}")
      expect(row.css(".compact-engage .engagements-radial-item").map { it["aria-label"] }).to eq(%w[Follow])
    end

    it "leaves rows alone on lists of records visitors cannot engage with" do
      create(:county)

      get counties_path

      expect(response.parsed_body.css(".list-row")).to be_present
      expect(response.parsed_body.css(".compact-engage")).to be_empty
    end

    it "answers a press with the compact button, closed, rather than the full bar" do
      sign_in lansing_voter

      post "/saved", params: { engageable_type: "Issue", engageable_id: housing_issue.id, kind: "favorite", variant: "radial" }, headers: turbo_stream

      stream = Nokogiri::HTML.fragment(response.body).at_css("turbo-stream[action='replace'][targets]")
      compact = stream.at_css("template details.engagements-radial")
      expect(compact["open"]).to be_nil
      expect(compact.at_css(".engagements-radial-indicator--favorite")["class"]).to include("is-active")
      expect(stream.at_css("nav.action-bar")).to be_nil
    end
  end

  describe "removing a mark" do
    let!(:favorite) { create(:engagement, actor: lansing_voter, engageable: housing_issue, kind: :favorite) }

    it "lets the voter who made it take it back" do
      sign_in lansing_voter

      delete engagements.engagement_path(favorite), headers: turbo_stream

      expect(Engagements::Engagement.exists?(favorite.id)).to be(false)
      expect(response.body).to match(%r{aria-pressed="false"[^>]*><svg[^>]*icon-heart.*?</svg><span class="action-label">Favorite</span>})
    end

    it "does not let another voter remove it" do
      sign_in flint_voter

      delete engagements.engagement_path(favorite), headers: turbo_stream

      expect(Engagements::Engagement.exists?(favorite.id)).to be(true)
    end
  end

  it "shows other visitors how many people favorite a record, but not who saved it" do
    create(:engagement, actor: lansing_voter, engageable: housing_issue, kind: :favorite)
    create(:engagement, actor: lansing_voter, engageable: housing_issue, kind: :bookmark)

    get issue_path(housing_issue)

    expect(response.body).to include('<span class="action-label">Favorite</span><span class="action-count">1</span>')
    expect(response.body).to include('<span class="action-label">Save</span></a>')
    expect(response.body).not_to match(%r{<span class="action-label">Save</span><span class="action-count">})
  end

  it "takes a hidden record out of that voter's lists only" do
    school_issue = create(:school_funding_issue)
    create(:engagement, actor: lansing_voter, engageable: school_issue, kind: :hide)

    sign_in lansing_voter
    get issues_path
    expect(response.body).not_to include("Inadequate School Funding")
    expect(response.body).to include("Affordable Housing Shortage")

    sign_in flint_voter
    get issues_path
    expect(response.body).to include("Inadequate School Funding")
  end

  it "takes a hidden approach out of that voter's approaches list only" do
    housing_program = create(:approach, :affordable_housing_program)
    create(:approach, :school_improvement_initiative)
    create(:engagement, actor: lansing_voter, engageable: housing_program, kind: :hide)

    sign_in lansing_voter
    get approaches_path
    expect(response.body).not_to include("Affordable Housing Development Program")
    expect(response.body).to include("School Improvement Initiative")

    sign_in flint_voter
    get approaches_path
    expect(response.body).to include("Affordable Housing Development Program")
  end

  describe "the saved page" do
    it "groups a voter's marks by kind, with the bar to undo each" do
      candidacy = create(:candidacy)
      create(:engagement, actor: lansing_voter, engageable: housing_issue, kind: :bookmark)
      create(:engagement, actor: lansing_voter, engageable: candidacy, kind: :follow)
      create(:engagement, actor: flint_voter, engageable: candidacy, kind: :favorite)

      sign_in lansing_voter
      get engagements_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("<h2>Saved</h2>", "<h2>Following</h2>")
      expect(response.body).not_to include("<h2>Favorites</h2>")
      expect(response.body).to include("Affordable Housing Shortage", ERB::Util.html_escape(candidacy.name))
      expect(response.body).to include(%(id="follow_action_bar_candidacy_#{candidacy.id}"))
      expect(response.body).to include(%(data-engagement-bar="action_bar_candidacy_#{candidacy.id}"))
      expect(response.body).to include(%(href="/saved"))
      expect(response.body).to include(%(data-share-url-value="http://www.example.com/candidacies/#{candidacy.id}"))
      expect(response.body).not_to include("/saved/saved", "/saved/candidacies", "/saved/voters")
    end

    it "names and links a slate as the slates engine shows it" do
      slate = TierLists::List.create!(owner: flint_voter, name: "Transit plans worth reading", privacy: :published)
      create(:engagement, actor: lansing_voter, engageable: slate, kind: :favorite)

      sign_in lansing_voter
      get engagements_path

      row = response.parsed_body.css(".saved-item").find { it.text.include?("Transit plans worth reading") }
      expect(row.at_css(".saved-type").text).to eq("Slate")
      expect(row.at_css(".saved-name")["href"]).to eq("/slates/#{slate.to_param}")
      expect(row.css(".action-label").map(&:text)).to eq(%w[Save Favorited Follow Share])
    end

    it "is only for signed-in voters" do
      sign_in_path = new_voter_session_path
      get "/saved"

      expect(response).to redirect_to(sign_in_path)
    end
  end
end
