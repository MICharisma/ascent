require "rails_helper"

RSpec.describe "Filtering the ballot and public lists" do
  include_context "Port Merritt ballot"

  it "applies search and status tabs without replacing the race heading" do
    create_race_for office_in(port_merritt, "Mayor"), :active
    visit races_path
    evaluate_script "document.querySelector('.index-header').dataset.mounted = 'yes'"
    fill_in "q", with: "Mayor"
    click_button "Apply"
    expect(page).to have_css(".list-row", text: "Mayor")
    expect(page).to have_css('.index-header[data-mounted="yes"]')

    find(".listing-tab", text: "Upcoming").click
    expect(page).to have_css(".index-empty")
    expect(page).to have_field("q", with: "Mayor")
    expect(page).to have_css('.index-header[data-mounted="yes"]')
    find(".filter-actions a").click
    expect(page).to have_css(".list-row", text: "Mayor")
  end

  it "searches the election calendar in place and supports a direct visit to the result" do
    visit elections_path
    evaluate_script "document.querySelector('.elections-header').dataset.mounted = 'yes'"
    fill_in "election-search", with: "No such election"
    click_button "Search"
    expect(page).to have_content("No elections match")
    expect(page).to have_css('.elections-header[data-mounted="yes"]')
    refresh
    expect(page).to have_field("election-search", with: "No such election")
  end

  it "keeps a reviewer in the pending queue after a decision" do
    reviewer = create :reviewer_voter
    channel = Channel.create!(platform: "website", handle: "city", review_status: "pending")
    sign_in reviewer
    visit channels_path(review_status: "pending")
    evaluate_script "document.querySelector('.index-header').dataset.mounted = 'yes'"
    click_button "Approve"
    expect(page).to have_content("Channel marked as approved.")
    expect(page).to have_content("No channels to review")
    expect(page).to have_css('.index-header[data-mounted="yes"]')
    expect(page).to have_current_path(channels_path(review_status: "pending"))
    expect(channel.reload.reviewed_by).to eq(reviewer)
  end

  it "searches for other races without rebuilding the ballot" do
    sign_in create(:voter)
    visit ballot_path
    evaluate_script "document.querySelector('.ballot-header').dataset.mounted = 'yes'"
    fill_in "place-search", with: "Elsewhere"
    click_button "Search"
    expect(page).to have_css(".elsewhere-none", text: "Elsewhere")
    expect(page).to have_css('.ballot-header[data-mounted="yes"]')
  end

  it "adds a former residence after correcting invalid dates in place" do
    voter = create(:voter)
    sign_in voter
    visit past_residences_path
    evaluate_script "document.querySelector('main').dataset.mounted = 'yes'"
    fill_in "history-search", with: "Port Mer"
    click_button "Search"
    click_link "I lived here"
    expect(page).to have_css('main[data-mounted="yes"] .claim-confirm')
    fill_in "started_on", with: "2019-01-01"
    fill_in "ended_on", with: "2016-05-31"
    click_button "Add to where I've lived"
    expect(page).to have_css(".claim-errors")
    fill_in "started_on", with: "2012-09-01"
    click_button "Add to where I've lived"
    expect(page).to have_css('main[data-mounted="yes"] .residence-town', text: "Port Merritt")
    expect(page).to have_current_path(past_residences_path)
    expect(voter.residences.count).to eq(1)
  end

  it "previews residence changes privately, then saves only on confirmation" do
    voter = create :voter
    sign_in voter
    visit new_residence_claim_path
    evaluate_script "document.querySelector('main').dataset.mounted = 'yes'"
    fill_in "claim-search", with: "Port Mer"
    click_button "Search"
    expect(page).to have_css('main[data-mounted="yes"]')
    click_button "I live here"
    expect(page).to have_content("Check this is right")
    expect(page).to have_css('main[data-mounted="yes"]')
    expect(page).to have_current_path(new_residence_claim_path(q: "Port Mer"))
    expect(voter.current_residences).to be_empty
    click_button "Make this my residence"
    expect(page).to have_current_path(ballot_path)
    expect(voter.reload.current_residence.jurisdiction).to eq(port_merritt)
  end
end
