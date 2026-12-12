# frozen_string_literal: true

TierLists.configure do |config|
  config.restricted_content_types = %w[ShoutOut Voter PublicMountain Channel Communication]
  config.list_label = "Slate"
  config.owner_class_name = "Voter"
  config.owner_resolver = ->(controller) { controller.current_voter }
  config.authenticate_owner = ->(controller) { controller.authenticate_voter! }
  config.moderator_resolver = ->(controller) { MixingBoard.configuration.authorize_adapter&.can_moderate?(controller.current_voter, nil) }
  config.default_owner = -> { Voter.first }
  # A slate's owner gets one-click tibs for the newest things they've saved, favorited or followed.
  config.shelf_label = "From your saved items"
  config.shelf_resolver = ->(voter) {
    sections = Views::Engagements::IndexView::SECTIONS
    Engagements::Engagement.readable_by(voter).where(actor: voter, kind: %w[bookmark favorite follow], engageable_type: TierLists.content_sources.keys)
      .recent_first.limit(60).includes(:engageable)
      .group_by(&:kind).sort_by { |kind, _| sections.keys.index(kind) }
      .to_h { |kind, engagements| [ sections.fetch(kind), engagements.map(&:engageable) ] }
  }
  config.default_item_classes = %w[
    Citizen Race Issue Stance Approach Topic Organization Party
    Candidacy Policy Communication PublicMountain Voter Municipality TierLists::List ShoutOut Election Channel State
  ]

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

  # Candidacies, municipalities and elections run to tens of thousands, so a generated slate draws a random handful.
  config.register_content_source(
    "Candidacy",
    records: ->(scope:, limit: nil) { Candidacy.still_running.with_election_context.includes(:citizen).order("random()").limit(limit) },
    designation: ->(candidacy) { candidacy.name },
    expression: ->(candidacy) { candidacy.race.election.name }
  )

  config.register_content_source(
    "Policy",
    records: ->(scope:) { Policy.includes(:governing_body) },
    designation: ->(policy) { policy.title },
    expression: ->(policy) { policy.governing_body.name }
  )

  config.register_content_source(
    "Communication",
    records: ->(scope:) { Communication.where.not(availability: "removed").includes(:channel) },
    designation: ->(communication) { communication.name },
    expression: ->(communication) { communication.channel&.name || communication.kind.humanize },
    embed_url: ->(communication) { communication.embed_url }
  )

  config.register_content_source(
    "PublicMountain",
    records: ->(scope:) { PublicMountain.joins(:voter).merge(Voter.publicly_visible) },
    designation: ->(mountain) { mountain.title },
    expression: ->(mountain) { mountain.snapshot["race_name"] }
  )

  config.register_content_source(
    "Voter",
    records: ->(scope:) { Voter.influencers.where(public_influencer: true).publicly_visible },
    designation: ->(influencer) { influencer.full_name },
    expression: ->(influencer) { influencer.handle }
  )

  config.register_content_source(
    "Municipality",
    records: ->(scope:, limit: nil) { Municipality.includes(:state, :county).order("random()").limit(limit) },
    designation: ->(municipality) { municipality.name },
    expression: ->(municipality) { [ municipality.county&.name, municipality.state.code ].compact_blank.join(" · ") }
  )

  config.register_content_source(
    "TierLists::List",
    records: ->(scope:) { TierLists::List.published },
    designation: ->(slate) { slate.name }
  )

  config.register_content_source(
    "ShoutOut",
    records: ->(scope:) { ShoutOut.live },
    designation: ->(shout_out) { shout_out.name },
    expression: ->(shout_out) { shout_out.message.truncate(80) }
  )

  config.register_content_source(
    "Election",
    records: ->(scope:, limit: nil) { Election.real.order("random()").limit(limit) },
    designation: ->(election) { election.name },
    expression: ->(election) { election.election_date.to_fs(:long) }
  )

  config.register_content_source(
    "Channel",
    records: ->(scope:) { Channel.approved },
    designation: ->(channel) { channel.name }
  )

  config.register_content_source(
    "State",
    records: ->(scope:) { State.all },
    designation: ->(state) { state.name },
    expression: ->(state) { state.code }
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

# A slate item links to its record's page; an influencer's page goes by invite token, and a channel or
# communication has only its original.
module TierListsEntityPaths
  def tier_lists_entity_path_for(item)
    case record = item.content
    when Voter then main_app.influencer_path(token: record.invite_token)
    when Channel, Communication then record.url
    else super
    end
  end
end

Rails.application.config.to_prepare do
  TierLists::List.normalizes :name, :description, with: PlainText::NORMALIZER
  TierLists::ApplicationController.skip_before_action :authorize_action_policy_resource!
  TierLists::ApplicationController.skip_verify_authorized
  TierLists::ApplicationController.helper(TierListsMainAppRouteFallback)
  TierLists::ApplicationController.helper(TierListsEntityPaths)
  ApplicationController.helper(TierLists::ListsHelper)
end
