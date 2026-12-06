# frozen_string_literal: true

# Shared by every case: the corpus for this SCENARIO_SEED, the people who sign in, and the
# helpers the cases use to approve their work through MixingBoard. Each lab account's password
# is LAB_PASSWORD.

require Rails.root.join("lib/ascent/lab/corpus")

LAB_PASSWORD = "LabPassword!2026" unless defined?(LAB_PASSWORD)

@lab_home_election = nil
@lab_corpus = Ascent::Lab::Corpus.new(seed: ENV.fetch("SCENARIO_SEED", Ascent::Lab::Corpus::DEFAULT_SEED))
Faker::Config.random = Random.new(@lab_corpus.seed)
FactoryBot.find_definitions unless FactoryBot.factories.registered?(:voter)

def corpus = @lab_corpus

# Where the lab residents live. The reference seeds supply Camillus, NY; a test database without
# them gets a small stand-in town.
def home_election
  @lab_home_election ||= Election.find_by(name: "Camillus General Election 2026") || begin
    election = FactoryBot.create(:election, election_date: Date.new(2026, 11, 3), status: "upcoming")
    3.times do
      race = FactoryBot.create(:race, :active, election: election)
      3.times { FactoryBot.create(:candidacy, race: race) }
    end
    election
  end
end

# Real (not fictional) people running in the home election, who can receive shout-outs.
def real_candidates
  home_election.candidacies.includes(:citizen).map(&:citizen).reject(&:fictional?).uniq
end

def lab_voter(label, email:, first_name:, last_name:, **attributes)
  voters.create label, unique_by: :email, email: email, first_name: first_name, last_name: last_name,
    password: LAB_PASSWORD, password_confirmation: LAB_PASSWORD, confirmed_at: Time.current, **attributes
end

# Approves a record waiting for review the way ModerationQueueController#record_decision! does,
# so the subject's own callbacks run and MixingBoard keeps the decision.
def approve(record, by: voters.steward)
  return record unless MixingBoard::ActorIdentity.normalized_status_of(record) == "pending"

  case record
  when Channel then record.approve!(by)
  when TierLists::List, TierLists::ListedItem then approve_slate_entry(record, by)
  else
    MixingBoard::Review.call(record: record, actor: by, action: "approve",
      status: MixingBoard::ActorIdentity.status_of(record), revision: MixingBoard::ActorIdentity.revision_of(record))
  end
  record.reload
end

def approve_slate_entry(record, by)
  record.apply_moderation_action!("approve")
  decision = MixingBoard::Decision.create!(subject: record, actor: by, actor_kind: "human", decision_mode: "human",
    action: "approve", from_status: "pending", to_status: "approved", revision: 1, disposition: "clean_approve",
    severity: "none", internal_reason: "Moderation decision", snapshot: MixingBoard::ActorIdentity.snapshot_of(record),
    created_at: Time.current)
  MixingBoard::Signals.emit_for_decision!(decision: decision, subject: record, owner: record.owner)
end

section :staff do
  lab_voter :steward, email: "lab.steward@example.test", first_name: "Renata", last_name: "Okonkwo",
    username: "lab_steward", display_name: "Renata (moderator)", role: "moderator"
  lab_voter :admin, email: "lab.admin@example.test", first_name: "Gordon", last_name: "Whitlock",
    username: "lab_admin", role: "admin"
end

section :seeded_channels do
  # The reference seeds import candidates' social channels as pending, and they would bury each
  # case's own work in the queue. The steward approves them first.
  Channel.where(review_status: "pending").find_each { approve it }
end

section :residents do
  3.times do |index|
    first_name, last_name = corpus.person(index)
    lab_voter :"resident#{index + 1}", email: "lab.voter#{index + 1}@example.test",
      first_name: first_name, last_name: last_name, username: "#{first_name}_#{last_name}".downcase.first(24),
      display_name: "#{first_name} #{last_name.first}."
  end
end
