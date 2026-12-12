# frozen_string_literal: true

Engagements.configure do |config|
  # These offer every kind. The models below offer only the kinds that suit them; a Party is stored as
  # an Organization, so it shares Organization's kinds.
  config.engageable_types = %w[Candidacy Race Issue Stance Citizen Municipality Election]
  config.register_kind :bookmark, types: %w[Policy PublicMountain TierLists::List Communication Approach]
  config.register_kind :favorite, types: %w[Organization PublicMountain TierLists::List Topic Communication Approach]
  config.register_kind :follow, types: %w[Policy Office Organization PublicMountain TierLists::List Voter Topic GoverningBody State]
  config.register_kind :hide, types: %w[Organization Voter]
  config.actor_resolver = ->(controller) { controller.current_voter }
  config.sign_in_path = ->(view) { view.main_app.new_voter_session_path }

  # A press on a list row's compact button answers with that button, closed; anywhere else, the full bar.
  config.action_bar_renderer = ->(view, record, summary) {
    if view.params[:variant] == "radial"
      view.render(partial: "engagements/engagements/radial_bar", locals: { record: record, summary: summary, actor: view.current_voter })
    else
      Views::Components::ActionBar.new(record: record, summary: summary)
    end
  }

  config.index_renderer = ->(view, engagements:, summary:, **) {
    engagements = engagements.select { |e| e.engageable_type != "TierLists::List" || e.engageable&.visible_to_viewer?(view.current_voter) }
    Views::Engagements::IndexView.new(engagements: engagements, summary: summary)
  }

  config.turbo_stream_renderer = ->(view, record:, kind:, action:, summary:) {
    row_id = view.dom_id(record, :"saved_#{kind}")
    component = if action == :destroy
      Views::Engagements::UndoPatch.new(record: record, kind: kind)
    else
      Views::Engagements::SavedRow.new(record: record, kind: kind, summary: summary, restoring: true)
    end
    view.turbo_stream.replace(row_id, view.render(component))
  }
end

Rails.application.config.to_prepare do
  # Engageable installs its own visible_to scope for hidden records. Slates
  # do not support hiding, and must keep Tier Lists' publication policy.
  unless TierLists::List.include?(Engagements::Engageable)
    TierLists::List.singleton_class.alias_method :readable_by, :visible_to
    TierLists::List.include Engagements::Engageable
    TierLists::List.singleton_class.alias_method :visible_to, :readable_by
  end

  Engagements::Engagement.scope :readable_by, ->(voter) {
    where.not(engageable_type: "TierLists::List").or(
      where(engageable_type: "TierLists::List", engageable_id: TierLists::List.visible_to(voter).select(:id))
    )
  }

  Engagements::EngagementsController.class_eval do
    before_action only: :create do
      if params[:engageable_type] == "TierLists::List"
        TierLists::List.visible_to(current_voter).find(params[:engageable_id])
      end
    end

    private

    def action_policy_target
      case action_name
      when "index", "create"
        Engagements::Engagement
      else
        params[:id] ? Engagements::Engagement.find(params[:id]) : Engagements::Engagement
      end
    end
  end
end
