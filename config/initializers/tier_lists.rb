# frozen_string_literal: true

TierLists.configure do |config|
  config.list_label = "Slate"
  config.owner_class_name = "Voter"
  config.owner_resolver = ->(controller) { controller.current_voter }
  config.authenticate_owner = ->(controller) { controller.authenticate_voter! }
  config.moderator_resolver = ->(controller) { MixingBoard.configuration.authorize_adapter&.can_moderate?(controller.current_voter, nil) }
  config.default_owner = -> { Voter.first }
  config.default_item_classes = %w[Citizen Race Issue Stance Approach Topic Organization Party]

  config.register_content_source(
    "Citizen",
    records: ->(scope:) { Citizen.real.with_names },
    designation: ->(citizen) { citizen.display_name }
  )

  config.register_content_source(
    "Race",
    records: ->(scope:) { Race.includes(:office, :election) },
    designation: ->(race) { race.name },
    expression: ->(race) { race.status&.humanize }
  )

  config.register_content_source(
    "Issue",
    records: ->(scope:) { Issue.includes(:topic) },
    designation: ->(issue) { issue.title },
    expression: ->(issue) { issue.topic&.title }
  )

  config.register_content_source(
    "Stance",
    records: ->(scope:) { Stance.includes(:approach, candidacy: [ :citizen, :election ]) },
    designation: ->(stance) { stance.name },
    expression: ->(stance) { stance.priority_level&.humanize }
  )

  config.register_content_source(
    "Approach",
    records: ->(scope:) { Approach.includes(:issue) },
    designation: ->(approach) { approach.title },
    expression: ->(approach) { approach.issue&.title }
  )

  config.register_content_source(
    "Topic",
    records: ->(scope:) { Topic.all },
    designation: ->(topic) { topic.title }
  )

  config.register_content_source(
    "Organization",
    records: ->(scope:) { Organization.where(type: "Organization").includes(:state) },
    designation: ->(org) { org.name },
    expression: ->(org) { [ org.abbreviation, org.kind&.humanize ].compact_blank.join(" · ").presence }
  )

  config.register_content_source(
    "Party",
    records: ->(scope:) { Party.includes(:state) },
    designation: ->(party) { party.name },
    expression: ->(party) { [ party.abbreviation, party.state&.name ].compact_blank.join(" · ").presence }
  )
end

module TierListsMainAppRouteFallback
  def method_missing(method_name, *args, **kwargs, &block)
    if method_name.to_s.end_with?("_path", "_url") && main_app.respond_to?(method_name)
      main_app.public_send(method_name, *args, **kwargs, &block)
    else
      super
    end
  end

  def respond_to_missing?(method_name, include_private = false)
    (method_name.to_s.end_with?("_path", "_url") && main_app.respond_to?(method_name)) || super
  end
end

Rails.application.config.to_prepare do
  TierLists::List.normalizes :name, :description, with: PlainText::NORMALIZER
  TierLists::ApplicationController.skip_before_action :authorize_action_policy_resource!
  TierLists::ApplicationController.skip_verify_authorized
  TierLists::ApplicationController.helper(TierListsMainAppRouteFallback)
  ApplicationController.helper(TierLists::ListsHelper)
end
