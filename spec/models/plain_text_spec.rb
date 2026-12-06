require "rails_helper"

RSpec.describe PlainText do
  # Every field a voter writes that other people read.
  let(:fields) do
    {
      Voter => %i[first_name last_name display_name],
      VoterStatement => %i[body],
      VoterLink => %i[label],
      ShoutOut => %i[message],
      ShoutOutDraft => %i[message],
      TierLists::List => %i[name description]
    }
  end

  it "drops direction controls and invisible word splitters from text voters write" do
    fields.each do |model, attributes|
      attributes.each do |attribute|
        record = model.new(attribute => "Vote‮ 31 rebmevoN‬ cl​own⁦ ⁩gri⁠fter﻿")
        expect(record.public_send(attribute)).to eq("Vote 31 rebmevoN clown grifter"), "#{model}##{attribute}"
      end
    end
  end

  it "keeps the joiners that emoji sequences and Persian spelling need" do
    family = "👨‍👩‍👧 at the polls"
    persian = "می‌خواهم"
    fields.each do |model, attributes|
      attributes.each do |attribute|
        expect(model.new(attribute => family).public_send(attribute)).to eq(family), "#{model}##{attribute}"
        expect(model.new(attribute => persian).public_send(attribute)).to eq(persian), "#{model}##{attribute}"
      end
    end
  end

  it "cleans the names in a mock election a voter makes" do
    election = MockElection.new(creator: create(:voter), name: "Class‮ noitcele‬ vote", election_date: 2.weeks.from_now,
      jurisdiction_id: create(:jurisdiction).id,
      races: [ { title: "School​ Board", candidates: [ "Avery⁦ Lin", "Jordan Okafor" ] } ]).save!

    expect(election.name).to eq("Class noitcele vote")
    expect(election.races.first.office.position.title).to eq("School Board")
    expect(election.candidates.map(&:last_name)).to include("Lin")
  end
end
