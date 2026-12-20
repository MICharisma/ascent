require "rails_helper"

RSpec.describe "Influencer connections" do
  let(:voter) { create(:voter) }
  let(:inviter) { create(:voter, public_influencer: true) }
  let(:first_connection) { create(:voter) }

  before do
    inviter.invites.create!(invitee: first_connection)
    sign_in voter
  end

  it "updates a profile's count and connection without closing what the voter was reading" do
    visit influencer_path(token: inviter.invite_token)
    find("#influencer-statements summary").click
    click_button "Connect"
    expect(page).to have_css("#influencer-statements[open]")
    expect(page).to have_css(".ballot-lede", text: "2 connected voters")
    expect(page).to have_css(".row-badge", text: "Connected")
    expect(page).to have_content("You are now connected to this influencer.")
    expect(voter.inviters).to contain_exactly(inviter)
  end

  it "re-ranks connections on the current leaderboard page" do
    ("A".."Y").each do |initial|
      leader = create(:voter, first_name: "Leader", last_name: initial, public_influencer: true)
      leader.invites.create!(invitee: first_connection)
    end
    visit invites_path(page: 2)
    evaluate_script "document.querySelector('.index-header').dataset.mounted = 'yes'"
    name = find(".list-row-title").text
    click_button "Connect"
    expect(page).to have_css('.index-header[data-mounted="yes"]')
    expect(page).to have_current_path(invites_path(page: 2))
    expect(page).to have_content("You are now connected to this influencer.")
    expect(page).not_to have_css(".list-row-title", text: name)
    expect(voter.inviters.sole.full_name).to eq(name)
    visit invites_path
    within(first(".list-row")) do
      expect(page).to have_content(name)
      expect(page).to have_content("2 connected voters")
      expect(page).to have_content("Connected")
    end
  end
end
