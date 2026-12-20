require "rails_helper"

# The moving chart and debounced slider have to run on the browser's real animation clock.
RSpec.describe "Saving and discarding mountain drafts", type: :system do
  let(:voter) { create(:voter) }
  let(:race) { create(:race, :active) }
  let(:candidate) { create(:candidacy, race: race) }

  before do
    Mountain.new(voter: voter, race: race).revise_draft!(ratings: { candidate.id.to_s => "350" }, baseline: "285")
    sign_in voter
    visit edit_mountain_path(race)
    page.execute_script "document.querySelector('main').dataset.mounted = 'yes'"
    click_button "List"
  end

  it "saves the latest slider value even before the draft debounce fires" do
    page.execute_script <<~JS
      const slider = document.querySelector('.rating-row[data-candidacy-id] input')
      slider.value = '380'
      slider.dispatchEvent(new Event('input', { bubbles: true }))
      document.querySelector('#mountain-save-bar .pill-button-summit').click()
    JS
    expect(page).to have_content("Mountain saved.")
    expect(page).to have_css('main[data-mounted="yes"] .mountain-page[data-view="list"]')
    expect(page).to have_css("#mountain-save-bar.is-clean", text: "Saved")
    expect(voter.ratings.find_by!(candidacy: candidate).rating).to eq(380)
  end

  it "discards the draft in place and keeps the same view" do
    click_button "Discard"
    expect(page).to have_content("Changes discarded.")
    expect(page).to have_css('main[data-mounted="yes"] .mountain-page[data-view="list"]')
    expect(page).to have_css("#mountain-save-bar.is-clean", text: "Saved")
    expect(voter.ratings).to be_empty
  end
end
