# frozen_string_literal: true

Rails.application.config.to_prepare do
  MixingBoard.configuration.authorize_adapter = MixingBoard::TableAuthorizer.new(
    domain: :ascent, role_for: :role.to_proc,
    actor_eligible: ->(actor) { actor.is_a?(Voter) },
    fallback: AscentModerationAuthorizer
  )
end

MixingBoard.configure do |config|
  config.default_attribution = "Ascent Moderation"
  config.report_reasons = %w[Harassment Spam Misinformation Impersonation Off-topic Other]
  config.event_handler = ->(event, actor, **properties) {
    Ahoy::Event.track(event, user: actor, **properties) if defined?(Ahoy::Event) && Ahoy::Event.respond_to?(:track)
  }

  config.register_subject "ShoutOut",
    category: :short_post,
    content_fields: [ :message, :target_name ],
    owner_column: :created_by_id,
    queue_includes: [ :created_by, { target_links: :target } ],
    queue_scope: ->(scope) { scope.where.not(funding_status: "unfunded") },
    queueable: true,
    reportable: true,
    appealable: true,
    promotable: true,
    civic_walled: false

  %w[WireResearchProposal StanceLinkProposal].each do |type|
    config.register_subject type,
      category: :claim,
      owner_column: :voter_id,
      queue_includes: [ :voter ],
      queue_scope: ->(scope) { scope.where(moderation_status: "pending") },
      queueable: true,
      reportable: false,
      appealable: false,
      promotable: false,
      civic_walled: true
  end

  config.register_subject "Channel",
    category: :identity_claim,
    status_column: :review_status,
    queue_includes: [ :owner ],
    queueable: true,
    reportable: false,
    appealable: false,
    promotable: false

  config.register_subject "PublicMountain",
    category: :list,
    queueable: false,
    reportable: true,
    appealable: true,
    promotable: true,
    civic_walled: true

  config.register_subject "Election",
    category: :other,
    queueable: false,
    reportable: true,
    appealable: false,
    promotable: false,
    civic_walled: true

  config.register_subject "VoterLink",
    category: :profile,
    content_fields: [ :label, :url ],
    owner_column: :voter_id,
    queue_scope: ->(scope) { scope.active.where(voter: Voter.influencers.publicly_visible.where(public_influencer: true)) },
    queueable: true,
    reportable: true,
    appealable: false,
    promotable: false

  config.register_subject "VoterStatement",
    category: :profile,
    content_fields: [ :body ],
    owner_column: :voter_id,
    queue_scope: ->(scope) { scope.active.where(voter: Voter.influencers.publicly_visible.where(public_influencer: true)) },
    queueable: true,
    reportable: true,
    appealable: false,
    promotable: false

  config.register_tier_lists
end
