require "rails_helper"

RSpec.describe "Historical links", type: :request do
  let(:state) { create(:state, :with_jurisdiction, code: "OR", name: "Oregon") }
  let(:county) { create(:county, :with_jurisdiction, state: state, name: "Lane County") }
  let(:citizen) { create(:citizen, first_name: "Marisol", last_name: "Vega") }

  def remember(record, number)
    HistoricalRecordId.insert!({ id: record.id, source_table: record.class.table_name, legacy_id: number })
  end

  it "serves the old people directory and pages for the same citizen, including HEAD" do
    remember(citizen, 14)
    get "/people"
    expect(response).to have_http_status(:ok)
    get "/people/14"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Marisol", "Vega")
    head "/people/14"
    expect(response).to have_http_status(:ok)
    get citizen_path(citizen)
    expect(response).to have_http_status(:ok)
  end

  it "returns 404 for an unmapped number, including a number from a different table" do
    remember(citizen, 14)
    get county_path(14)
    expect(response).to have_http_status(:not_found)
    get "/people/999999999999999999999999"
    expect(response).to have_http_status(:not_found)
  end

  it "resolves a ballot card using the same number as its candidacy" do
    candidacy = create(:candidacy, citizen: citizen, race: create(:race, :active), party_label: nil)
    remember(candidacy, 15)
    get candidacy_card_path(15)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("card_candidacy_#{candidacy.id}", citizen_path(citizen))
  end

  it "keeps redirects for merges made both before and after conversion" do
    old_uuid = SecureRandom.uuid_v7
    HistoricalRecordId.insert!({ id: old_uuid, source_table: "citizens", legacy_id: 14 })
    [ "13", old_uuid ].each do |old_id|
      CitizenMerge.create!(old_citizen_id: old_id, citizen: citizen,
        main_character_entity_id: SecureRandom.uuid, performed_by: "maintainer", snapshot: {})
    end
    [ 13, 14 ].each do |number|
      get "/people/#{number}"
      expect(response).to have_http_status(:moved_permanently)
      expect(response).to redirect_to(citizen_path(citizen))
    end
  end

  it "resolves a numeric filter and a nested route without losing the search" do
    remember(state, 11)
    create(:municipality, state: state, name: "Portland")
    create(:municipality, state: state, name: "Eugene")
    get "/states/11/municipalities", params: { q: "Portland" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Portland")
    expect(response.body).not_to include("Eugene")
    remember(county, 11)
    get counties_path, params: { state_id: 11 }
    expect(response.body).to include(county_path(county))
  end

  it "loads the parent issue from the resolved nested path" do
    approach = create(:approach)
    remember(approach.issue, 28)
    get "/issues/28/approaches"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(approach.title, approach.issue.title)
    head "/issues/28/approaches"
    expect(response).to have_http_status(:ok)
  end

  it "looks up parties in the organizations table without treating a non-party as a party" do
    party = Party.create!(name: "Harbor Party", state: state)
    remember(party, 15)
    remember(create(:organization), 16)
    get party_path(15)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(party.name)
    get party_path(16)
    expect(response).to have_http_status(:not_found)
  end

  it "downloads the same boundary for a numeric place and UUID" do
    remember(county, 11)
    shape = RGeo::Geos.factory(srid: 4326).parse_wkt("MULTIPOLYGON(((-124 43,-122 43,-122 45,-124 45,-124 43)))")
    county.jurisdiction.boundaries.create!(geometry: shape, valid_from: Date.new(2024, 1, 1))
    get "/boundary_outlines/County/#{county.id}.svg"
    expect(response).to have_http_status(:ok)
    svg = response.body
    get "/boundary_outlines/County/11.svg"
    expect(response).to have_http_status(:ok)
    expect(response.body).to eq(svg)
  end

  it "does not translate a write to an old number" do
    remember(citizen, 14)
    patch citizen_path(14), params: { citizen: { first_name: "Changed" } }
    expect(response).to have_http_status(:not_found)
    expect(citizen.reload.first_name).to eq("Marisol")
  end
end
