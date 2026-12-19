# frozen_string_literal: true

require "rails_helper"

RSpec.describe Views::Mountains::MountainChart, type: :view do
  it "collects the read-only columns in block order without adding editable controls" do
    race = create(:race)
    first, second, third = create_list(:candidacy, 3, race: race)
    html = described_class.new(baseline: 250).render_in(view) do |chart|
      chart.candidacy first, rating: 400, approved: true
      chart.candidacy second, rating: 0
      chart.candidacy third
    end

    chart = Nokogiri::HTML5.fragment(html)
    columns = chart.css(".candidate-column")
    expect(columns.map { |column| column["data-rating"] }).to eq([ "400", "0", nil ])
    expect(columns.css(".column-name").map(&:text)).to eq([ first, second, third ].map { it.citizen.name })
    expect(chart.css(".mountain-left-edge").size).to eq(1)
    expect(chart.css("[data-rating-input-id], [data-role='rating-area']")).to be_empty
    expect(chart.css(".rating-dot").map { it["title"] }).to eq([ "Rating: 400 (Approved)", "Rating: 0 (Disapproved)", "Not rated" ])
  end
end
