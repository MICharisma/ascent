# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Voter home", type: :request do
  include_context "Port Merritt ballot"

  it "leads with unfinished work on the voter's own ballot" do
    mayor = create_race_for(office_in(port_merritt, "Mayor"))
    house = create_race_for(office_in(congressional_7, "U.S. House"))
    house.office.update!(seat_code: "DISTRICT_7")
    other = create_race_for(office_in(ward_2, "Other ward"))
    voter.mountain_drafts.create!(race: house, baseline: 320)
    voter.mountain_drafts.create!(race: other, baseline: 190)
    create(:voter).mountain_drafts.create!(race: mayor, baseline: 370)
    sign_in voter

    get root_path

    expect(response).to have_http_status(:ok)
    home = response.parsed_body.at_css(".voter-home")
    expect(home.at_css("h1").text).to include("Rosa")
    expect(home.at_css(".ascent-demo")["href"]).to eq(edit_mountain_path(house))
    expect(home.css(".ballot-preview a").map { it["href"] }).to eq([ edit_mountain_path(house), edit_mountain_path(mayor) ])
    expect(home.at_css("header").text).to include("District 7", "Keep going")
    expect(home.at_css(".ballot-preview").text).to include("U.S. House District 7", "Not started")
    expect(home.text).not_to include("Other ward")
    expect(response.headers["Cache-Control"]).to include("no-store")
    expect(response.parsed_body.at_css("meta[name=turbo-cache-control]")["content"]).to eq("no-cache")
    expect(response.parsed_body.at_css("title").text).not_to include("Rosa")
  end

  it "opens a new race and offers a review once every mountain is saved" do
    race = create_race_for(office_in(port_merritt, "Mayor"))
    candidate = create(:candidacy, race: race)
    sign_in voter

    get root_path
    expect(response.parsed_body.at_css(".ascent-demo")["href"]).to eq(edit_mountain_path(race))
    Mountain.new(voter: voter, race: race).publish!(ratings: { candidate.id => 375 }, baseline: 290)

    get root_path
    expect(response.parsed_body.at_css(".ascent-demo")["href"]).to eq(ballot_path)
    expect(response.parsed_body.at_css(".voter-home").text).to include("1 of 1 saved")
  end

  it "offers races elsewhere when no local races are open" do
    sign_in voter
    get root_path

    expect(response.parsed_body.at_css(".ascent-demo")["href"]).to eq(ballot_path(anchor: "elsewhere"))
    expect(response.parsed_body.at_css(".voter-home").text).to include("No open races")
  end

  it "helps a new voter find their ballot and keeps the public overview available" do
    sign_in create(:voter, first_name: "Mira")
    get root_path

    expect(response.parsed_body.at_css(".ascent-demo")["href"]).to eq(new_residence_claim_path)
    expect(response.parsed_body.at_css("a[href='#{root_path(overview: true)}']").text).to include("Overview")

    get root_path(overview: true)
    expect(response.parsed_body.at_css(".ascent-landscape").text).to include("Explore the Mountain Demo")
    expect(response.parsed_body.at_css(".voter-home")).to be_nil
  end
end
