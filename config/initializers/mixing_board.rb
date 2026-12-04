# frozen_string_literal: true

Rails.application.config.to_prepare do
  MixingBoard.configuration.authorize_adapter = MixingBoard::TableAuthorizer.new(
    fallback: AscentModerationAuthorizer
  )
end

MixingBoard.configure do |config|
  config.default_attribution = "Ascent Moderation"
  config.event_handler = ->(event, actor, **properties) {
    Ahoy::Event.track(event, user: actor, **properties) if defined?(Ahoy::Event) && Ahoy::Event.respond_to?(:track)
  }

  config.register_subject "ShoutOut",
    category: :short_post,
    content_fields: [ :message, :target_name ],
    queue_scope: ->(scope) { scope.where.not(funding_status: "unfunded") },
    reportable: true,
    appealable: true,
    promotable: true,
    civic_walled: false

  config.register_subject "Channel",
    category: :identity_claim,
    status_column: :review_status,
    reportable: false,
    appealable: false,
    promotable: false

  config.register_subject "PublicMountain",
    category: :list,
    reportable: true,
    appealable: true,
    promotable: true,
    civic_walled: true

  config.register_subject "Election",
    category: :other,
    reportable: true,
    appealable: false,
    promotable: false,
    civic_walled: true

  config.register_subject "VoterLink",
    category: :profile,
    reportable: true,
    appealable: false,
    promotable: false

  config.register_subject "VoterStatement",
    category: :profile,
    reportable: true,
    appealable: false,
    promotable: false

  config.register_subject "TierLists::List",
    category: :list,
    status_column: :privacy,
    pending_values: %w[unreviewed unreviewed_secret],
    reportable: true,
    appealable: false,
    promotable: false

  config.register_subject "TierLists::ListedItem",
    category: :list,
    status_column: :privacy,
    pending_values: %w[unreviewed unreviewed_secret],
    reportable: true,
    appealable: false,
    promotable: false
end
