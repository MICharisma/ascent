require "rails_helper"

RSpec.describe "Editing influencer content" do
  it "keeps unsaved fields while adding, reordering and saving other items" do
    voter = create(:voter)
    first = voter.voter_statements.create!(body: "First statement")
    second = voter.voter_statements.create!(body: "Second statement")
    sign_in voter
    visit influencer_profile_path
    evaluate_script "document.querySelector('main').dataset.mounted = 'yes'"
    fill_in "voter_link_new_label", with: "An unfinished link"
    fill_in "voter_statement_#{first.id}_body", with: "An unfinished statement"
    fill_in "voter_statement_new_body", with: "Third statement"
    click_button "Add statement"
    expect(page).to have_content("Statement added.")
    within("#voter_statement_#{second.id}") { click_button "Move up" }
    expect(page).to have_css('#statements article:first-of-type#voter_statement_' + second.id)
    expect(page).to have_field("voter_statement_#{first.id}_body", with: "An unfinished statement")
    within("#voter_statement_#{first.id}") { click_button "Save statement" }
    expect(page).to have_content("Statement saved.")
    expect(first.reload.body).to eq("An unfinished statement")
    expect(page).to have_field("voter_link_new_label", with: "An unfinished link")
    expect(page).to have_css('main[data-mounted="yes"]')
  end

  it "toggles a voter's visibility without rebuilding the moderator's view" do
    voter = create(:voter)
    sign_in create(:moderator_voter)
    visit voter_path(voter)
    evaluate_script "document.querySelector('main').dataset.mounted = 'yes'"
    click_button "Hide profile"
    expect(page).to have_button("Unhide profile")
    expect(voter.reload).to be_profile_hidden
    click_button "Unhide profile"
    expect(page).to have_css('main[data-mounted="yes"]')
    expect(voter.reload).not_to be_profile_hidden
  end
end
