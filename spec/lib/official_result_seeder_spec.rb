require "rails_helper"
require Rails.root.join("db", "seeds", "data_paths")
require Rails.root.join("db", "seeds", "official_result_seeder")

RSpec.describe OfficialResultSeeder do
  let(:race) { create(:race, status: "upcoming", entity_code: "RACE-USA-ZZ-SENATOR-2026_GENERAL") }
  let!(:incumbent) { create(:candidacy, race: race, entity_code: "CANDIDACY-USA-ZZ-SENATOR-2026_GENERAL-INCUMBENT_IN_2A") }
  let!(:challenger) { create(:candidacy, race: race, entity_code: "CANDIDACY-USA-ZZ-SENATOR-2026_GENERAL-CHALLENGER_CH_3B") }
  let(:result) do
    {
      "race" => race.entity_code,
      "decided_by" => "plurality",
      "total_votes" => 1_000,
      "candidates" => [
        { "candidacy" => incumbent.entity_code, "votes" => 612, "winner" => true },
        { "candidacy" => challenger.entity_code, "votes" => 380 }
      ],
      "other_votes" => [ { "label" => "Write-ins", "votes" => 8 } ]
    }
  end

  it "records each candidacy's certified votes and share of the total, and closes the race" do
    described_class.seed_result(result)

    expect(race.official_results.by_votes.map { [ it.candidacy, it.votes, it.vote_share.to_f, it.winner ] }).to eq([
      [ incumbent, 612, 61.2, true ],
      [ challenger, 380, 38.0, false ]
    ])
    expect(race.reload).to have_attributes(decided_by: "plurality", status: "completed")
  end

  it "updates the same records when seeded again" do
    described_class.seed_result(result)
    result["candidates"].first["votes"] = 611
    result["other_votes"].first["votes"] = 9

    expect { described_class.seed_result(result) }.not_to change(OfficialResult, :count)
    expect(race.official_results.find_by(candidacy: incumbent)).to have_attributes(votes: 611, vote_share: 61.1)
  end

  it "follows a candidacy's retired code to the candidacy that kept its record" do
    EntityCode.create!(namespace: "MIC", catalog: "ASC", code: "CANDIDACY-USA-ZZ-SENATOR-2026_GENERAL-INCUMBENT_IN_9Z",
                       canonical_code: incumbent.entity_code, record: incumbent)
    result["candidates"].first["candidacy"] = "CANDIDACY-USA-ZZ-SENATOR-2026_GENERAL-INCUMBENT_IN_9Z"

    described_class.seed_result(result)

    expect(race.official_results.winners.map(&:candidacy)).to eq([ incumbent ])
  end

  it "refuses a file whose votes don't add up to the certified total" do
    result["total_votes"] = 1_001

    expect { described_class.seed_result(result, location: "zz.yml") }
      .to raise_error(described_class::Error, "zz.yml: votes add up to 1000, but the certified total is 1001")
    expect(OfficialResult.count).to eq(0)
  end

  it "refuses a candidacy code that names no candidacy" do
    result["candidates"].first["candidacy"] = "CANDIDACY-USA-ZZ-SENATOR-2026_GENERAL-NOBODY_NB_4C"

    expect { described_class.seed_result(result) }.to raise_error(described_class::Error, /no Candidacy has the code/)
    expect(OfficialResult.count).to eq(0)
  end

  describe "the data files" do
    it "each cite an official source and decide one 2026 Senate, House or local race" do
      paths = described_class.paths
      expect(paths.map { File.basename(File.dirname(File.dirname(it))) }.uniq).to contain_exactly("senate", "house", "local")

      paths.each do |path|
        data = YAML.load_file(path).fetch("result")
        local = File.basename(File.dirname(File.dirname(path))) == "local"

        if local
          expect(data.fetch("race")).to match(/\ARACE-USA-[A-Z]{2}-[A-Z0-9_-]+-2026_(GENERAL|SPECIAL)\z/), path
          expect(data.fetch("candidates").count { it["winner"] }).to be >= 1, path
        else
          expect(data.fetch("race")).to match(/\ARACE-USA-[A-Z]{2}-(SENATOR|CONGRESS-CD_(\d+|AL))-2026_GENERAL\z/), path
          expect(data.fetch("candidates").count { it["winner"] }).to eq(1), path
        end
        expect(Race::DECIDED_BY).to include(data.fetch("decided_by")), path
        expect(data.fetch("source").fetch("url")).to start_with("https://"), path
      end
    end
  end
end
