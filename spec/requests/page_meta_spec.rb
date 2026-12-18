require "rails_helper"

# Every page is titled "Page · Ascent" and carries a description and a canonical link. Record pages take their title and description from their header unless they name something sharper.
RSpec.describe "Page titles and meta tags", type: :request do
  def head_of(path)
    get path
    Nokogiri::HTML(response.body).at_css("head")
  end

  it "titles the home page with the site first and its tagline" do
    head = head_of(root_path)

    expect(head.at_css("title").text).to eq("Ascent · Expressive approval voting")
    expect(head.at_css("meta[name=description]")["content"]).to start_with("Rank every candidate on a mountain")
  end

  it "gives link previews the page's own title and address" do
    head = head_of(glossary_path)

    expect(head.at_css("meta[property='og:title']")["content"]).to eq("Schema glossary")
    expect(head.at_css("meta[property='og:url']")["content"]).to eq(head.at_css("link[rel=canonical]")["href"])
  end

  it "takes a record page's title and description from its header" do
    topic = create(:topic, title: "Housing & Development", description: "Zoning, rent and the supply of homes.")

    head = head_of(topic_path(topic))

    expect(head.at_css("title").text).to eq("Housing & Development · Ascent")
    expect(head.at_css("meta[name=description]")["content"]).to eq("Zoning, rent and the supply of homes.")
  end

  context "on a race's page" do
    include_context "Port Merritt ballot"

    let(:office) { office_in(ward_4, "City Council") }
    let(:race) { create_race_for(office, :active, name: "Port Merritt Municipal Election") }

    it "names the office and the election's year rather than the bare position" do
      head = head_of(race_path(race))

      expect(head.at_css("title").text).to eq("#{office.name}, #{race.election.election_date.year} · Ascent")
    end

    it "asks search engines to skip it outside production, though the race is a real one" do
      head = head_of(race_path(race))

      expect(head.at_css("meta[name=robots]")["content"]).to eq("noindex")
    end
  end
end
