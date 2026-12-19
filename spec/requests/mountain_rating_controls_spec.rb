# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Mountain rating controls", type: :request do
  it "keeps the chart, phone sliders and submitted values in sync across a draft" do
    race = create(:race, :active)
    voter = create(:voter)
    unrated, zero, at_baseline, approved = create_list(:candidacy, 4, race: race)
    create(:rating, voter: voter, candidacy: zero, rating: 0)
    create(:rating, voter: voter, candidacy: approved, rating: 150)
    create_list(:stance, 2, candidacy: approved)
    sign_in voter

    patch draft_mountain_path(race), params: { ratings: { at_baseline.id => "200", approved.id => "405" }, baseline: "200" }, as: :json
    expect(response).to have_http_status(:ok)
    get edit_mountain_path(race)
    page = Nokogiri::HTML5(response.body)

    [
      [ unrated, nil, "unrated", "unrated" ],
      [ zero, 0, "not-approved", "disapproved" ],
      [ at_baseline, 200, "not-approved", "disapproved" ],
      [ approved, 405, "approved", "approved" ]
    ].each do |candidate, value, state, dot|
      column = page.at_css(%(.candidate-column[data-candidacy-id="#{candidate.id}"]))
      row = page.at_css(%(.rating-row[data-candidacy-id="#{candidate.id}"]))
      field = page.at_css(%(input[name="ratings[#{candidate.id}]"]))
      expect(column["data-rating-input-id"]).to eq(field["id"])
      expect(column["data-rating"]).to eq(value&.to_s)
      expect(field["value"]).to eq(value&.to_s)
      expect(column.at_css(".rating-dot.#{dot}")).to be_present
      expect(row["data-state"]).to eq(state)
      expect(row.at_css(".rating-slider")["value"]).to eq((value || 0).to_s)
      expect(row.at_css(".rating-row-value").text).to eq(value&.to_s || "—")
    end

    expect(page.css(".stance-count a").map(&:text)).to eq([ "2 policy positions" ])
  end
end
