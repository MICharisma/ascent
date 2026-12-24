require "rails_helper"
require Rails.root.join("db/seeds/profile_scenario_seeder")

RSpec.describe "Accessibility shell and media", type: :request do
  it "renders html lang='en', a skip link, and #main-content landmark" do
    get root_path
    expect(response).to have_http_status(:ok)

    document = Nokogiri::HTML(response.body)
    expect(document.at_css("html")["lang"]).to eq("en")
    expect(document.at_css("a.skip-link")["href"]).to eq("#main-content")
    expect(document.at_css("main#main-content")["tabindex"]).to eq("-1")
  end

  it "renders captions track and collapsible transcript on CommunicationGallery videos" do
    create(:state, :with_jurisdiction, name: "New York")
    result = ProfileScenarioSeeder.new.seed!
    candidacy = Election.find(result[:election_id]).candidacies.includes(:citizen).find { it.citizen.full_name == "Marisol Vega" }

    get candidacy_path(candidacy)
    expect(response).to have_http_status(:ok)

    document = Nokogiri::HTML(response.body)
    track = document.at_css("video track[kind='captions']")
    expect(track["src"]).to eq("/media/marisol-vega-introduction.vtt")
    expect(track["srclang"]).to eq("en")
    expect(document.at_css("details.communication-transcript summary").text).to eq("Transcript")
    expect(document.at_css(".communication-transcript-body").text).to include("Marisol Vega")
  end
end
