# frozen_string_literal: true

# Ascent at its extremes: names from one letter to the display-name limit, long hyphenated and
# accented surnames, Arabic, Chinese and Devanagari, emoji, and tokens with no place to break;
# shout-outs in every lettering style from one character to a full letter; slates with 0, 1 and
# 25+ items; a mock race with 26 candidates and a long office title; and an influencer profile
# with long statements and links. All of it is approved, so it shows where the public sees it.
#
# Sign in as lab.layout1@example.test through lab.layout8@example.test.

seed "base"

layout = Ascent::Lab::Corpus
targets = real_candidates.presence || raise("The home election has no real candidates to target")

people = layout::LAYOUT_PEOPLE.each_with_index.map do |person, index|
  lab_voter :"layout#{index + 1}", email: "lab.layout#{index + 1}@example.test", **person
end

section :residences do
  people.each { it.claim_residence!(home_election.jurisdiction) unless it.residences.current.exists? }
end

section :shout_outs do
  messages = [ "!", layout::UNBROKEN, layout::EMOJI_DENSE, layout::LONG_PARAGRAPH,
    "شكراً لترشحك. نحتاج إلى حافلات أكثر في الصباح الباكر.", "感谢您参选。请多关注社区公园和图书馆的开放时间。",
    "आपके प्रचार के लिए धन्यवाद। बस सेवा पर ध्यान दें।", "Thank you" ]
  styles = ShoutOuts::Style::BLASTS.product(ShoutOuts::Style::BOOMS).shuffle(random: corpus.random)
  people.zip(messages, styles).each_with_index do |(author, message, (blast, boom)), index|
    draft = ShoutOutDraft.create!(author: author, targets: targets.rotate(index).first(index.even? ? 1 : 3),
      message: message, blast: blast, boom: boom)
    approve ShoutOutSubmission.call(draft: draft, revision: draft.lock_version)
  end
end

section :slates do
  everyone = Citizen.real.where(id: Candidacy.where(race: people.first.ballot.races).select(:citizen_id)).distinct.to_a
  everyone += Array.new([ 26 - everyone.size, 0 ].max) { FactoryBot.create(:citizen, fictional: false) }

  [ [ "Q", "", [] ],
    # tier_lists can't slug a name with underscores yet, so this one runs the words together.
    [ layout::UNBROKEN.delete("_"), layout::UNBROKEN, everyone.first(1) ],
    [ "Every real candidate on the Camillus ballot, ranked", layout::LONG_PARAGRAPH, everyone.first(30) ] ]
    .each_with_index do |(name, description, citizens), index|
      slate = TierLists::List.create!(name: name, description: description, owner: people[index], privacy: :unreviewed)
      citizens.each { slate.listed_items.create!(content: it, designation: it.display_name, privacy: :unreviewed) }
      approve slate
      slate.listed_items.each { approve it }
    end
end

section :crowded_mock_election do
  creator = people[1]
  election = MockElection.new(creator: creator, name: "#{layout::LONG_RACE_TITLE} — classroom practice ballot",
    description: layout::LONG_PARAGRAPH, election_date: Date.new(2027, 11, 2), jurisdiction_id: home_election.jurisdiction_id,
    races: [ { title: layout::LONG_RACE_TITLE, candidates: layout::CROWDED_CANDIDATES },
             { title: "Q", candidates: [ "Al Wu", "Bo Ng" ] } ]).save!

  crowded = election.races.max_by { it.candidacies.size }
  people.first(3).each_with_index do |voter, index|
    ratings = crowded.candidacies.to_h { [ it.id, corpus.rating(100 + (index * 140)) ] }
    Mountain.new(voter: voter, race: crowded).publish!(ratings: ratings, baseline: 250)
  end
end

section :influencer_profile do
  influencer = people.last
  influencer.update!(public_influencer: true)
  people.first(3).each { Invite.find_or_create_by!(inviter: influencer, invitee: it) }
  [ layout::LONG_PARAGRAPH, layout::UNBROKEN, layout::EMOJI_DENSE, "Q" ].each { influencer.voter_statements.create!(body: it) }
  [ layout::LONG_LINK, [ layout::UNBROKEN, "https://www.example.org/#{layout::UNBROKEN}" ], [ "Q", "https://www.ongov.net/" ] ]
    .each { |label, url| influencer.voter_links.create!(label: label, url: url) }
end
