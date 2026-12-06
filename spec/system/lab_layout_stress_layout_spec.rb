require "rails_helper"

# Every page the layout_stress lab case fills, at phone width: long and unbroken names, non-Latin
# scripts, emoji, crowded races and slates must not push the page sideways.
RSpec.describe "Layout under the layout_stress lab case", :oaken, type: :system do
  before do
    load_oaken_scenario "cases/layout_stress", seed: 99_003
    sign_in Voter.find_by!(email: "lab.layout1@example.test")
    phone_viewport
  end

  it "fits shout-outs, slates, a crowded mock race and a long influencer profile on a phone" do
    owners = Voter.where("email LIKE 'lab.layout%@example.test'")
    crowded = Race.joins(office: :position).find_by!(positions: { title: Ascent::Lab::Corpus::LONG_RACE_TITLE })
    influencer = owners.find_by!(public_influencer: true)

    expect_pages_to_fit "/feed", "/slates", "/ballot",
      *TierLists::List.where(owner: owners).map { "/slates/#{it.slug}" },
      "/elections/#{crowded.election_id}", "/mountains/#{crowded.id}",
      "/influencers/#{influencer.invite_token}", "/voters/#{owners.first.id}"
  end
end
