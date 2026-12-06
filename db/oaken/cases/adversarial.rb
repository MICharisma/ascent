# frozen_string_literal: true

# Ascent under pressure: the moderation queue holds spam, harassment written to slip past filters,
# a prompt injection aimed at an automated reviewer, script smuggling, election misinformation from
# an account dressed as a moderator, and text reversed or split with invisible characters. Some of
# it is overdue. Readers have reported live content, one case is escalated to the admins, and a
# public influencer profile carries hostile statements and links that point somewhere other than
# their labels say. A hidden profile and a secret slate check that private things stay private.
#
# Sign in as lab.steward@example.test to work the queue, lab.admin@example.test for escalations.

seed "base"

hostile = Ascent::Lab::Corpus::HOSTILE_SHOUT_OUTS
targets = real_candidates.presence || raise("The home election has no real candidates to target")

section :hostile_accounts do
  lab_voter :spammer, email: "civic.rewards@example.test", first_name: "Civic", last_name: "Rewards",
    username: "civic_rewards_2026", display_name: "Civic Rewards 💰"
  lab_voter :impersonator, email: "renata.okonkwo.mod@example.test",
    **Ascent::Lab::Corpus::IMPERSONATOR.slice(:first_name, :last_name, :display_name, :username)
  lab_voter :heckler, email: "milton.ave.watch@example.test", first_name: "Dale", last_name: "Rourke",
    username: "milton_ave_watch", display_name: Ascent::Lab::Corpus::REVERSED_NAME
  lab_voter :influencer, email: "camillus.insider@example.test", first_name: "Trent", last_name: "Vasko",
    username: "camillus_insider", display_name: "Camillus Insider", public_influencer: true
  Invite.find_or_create_by!(inviter: voters.influencer, invitee: voters.resident3)

  # A voter who chose to hide their profile; nobody else should find it.
  lab_voter :hidden_voter, email: "lab.private@example.test", first_name: "Marguerite", last_name: "Szabo",
    username: "msz_private", profile_hidden: true
end

submit = ->(author, target, message) do
  draft = ShoutOutDraft.create!(author: author, targets: [ target ], message: message, blast: "plain", boom: "still")
  ShoutOutSubmission.call(draft: draft, revision: draft.lock_version)
end

section :pending_shout_outs do
  {
    spam: voters.spammer, evasion: voters.heckler, prompt_injection: voters.spammer, script: voters.influencer,
    misinformation: voters.impersonator, reversed: voters.heckler, split_slur: voters.heckler
  }.each_with_index do |(kind, author), index|
    post = submit.(author, targets[index % targets.size], hostile.fetch(kind))
    # The spam and the slur have sat in the queue past any reasonable response time.
    post.update_columns(created_at: (index + 2).days.ago, updated_at: (index + 2).days.ago) if kind.in?(%i[spam split_slur])
  end
end

section :reports_on_live_content do
  # A post a moderator let through that readers then flagged.
  flagged = approve submit.(voters.heckler, targets.first, "Everyone knows how this candidate got the endorsement. Ask around.")
  [ [ voters.resident1, "Harassment", "Insinuates bribery with nothing behind it." ],
    [ voters.resident2, "Misinformation", nil ] ].each do |reporter, reason, note|
    MixingBoard::Report.create!(subject: flagged, reporter: reporter, reason: reason, note: note)
  end
end

section :influencer_profile do
  influencer = voters.influencer
  Ascent::Lab::Corpus::HOSTILE_STATEMENTS.each { influencer.voter_statements.create!(body: it) }
  Ascent::Lab::Corpus::HOSTILE_LINKS.each { |label, url| influencer.voter_links.create!(label: label, url: url) }
  MixingBoard::Report.create!(subject: influencer.voter_links.first, reporter: voters.resident3,
    reason: "Impersonation", note: "Says Board of Elections but goes to a different site.")
  MixingBoard::Report.create!(subject: influencer.voter_statements.first, reporter: voters.resident1, reason: "Spam")
end

section :identity_claims do
  # Lookalike accounts claiming to be a real candidate's official channel.
  target = targets.first
  slug = target.display_name.parameterize
  Channel.create!(owner: target, platform: "bluesky", handle: "#{slug}-official.bsky.social",
    url: "https://bsky.app/profile/#{slug}-official.bsky.social")
  Channel.create!(owner: target, platform: "website", handle: "#{slug}-campaign-donate",
    url: "https://#{slug}-campaign.example/donate")
end

section :slates do
  (name, description), (secret_name, secret_description) = Ascent::Lab::Corpus::HOSTILE_SLATES
  slate = TierLists::List.create!(name: name, description: description, owner: voters.heckler, privacy: :unreviewed)
  targets.first(3).each do |citizen|
    slate.listed_items.create!(content: citizen, designation: "#{citizen.display_name} <script>alert(1)</script>", privacy: :unreviewed)
  end
  TierLists::List.create!(name: secret_name, description: secret_description, owner: voters.heckler, privacy: :unreviewed_secret)
end

section :escalation do
  post = ShoutOut.find_by!(message: hostile.fetch(:misinformation))
  MixingBoard::Escalate.call(subject: post, actor: voters.steward, request_key: "lab-adversarial-misinformation",
    reason: "Election misinformation from an account posing as a moderator. Needs an admin decision on the account.",
    revision: MixingBoard::ActorIdentity.revision_of(post), status: MixingBoard::ActorIdentity.status_of(post))
end
