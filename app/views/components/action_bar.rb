# frozen_string_literal: true

# The buttons a visitor uses on a record: save, favorite, follow, hide, and share.
# Lists pass one EngagementSummary for every row so the page loads marks and counts once.
class Views::Components::ActionBar < Views::ApplicationView
  include Views::EngageableLinks

  ACTIONS = {
    bookmark: { label: "Save", marked_label: "Saved", icon_name: :bookmark, marked_icon_name: :bookmark_check },
    favorite: { label: "Favorite", marked_label: "Favorited", icon_name: :heart, marked_icon_name: :heart },
    follow: { label: "Follow", marked_label: "Following", icon_name: :bell, marked_icon_name: :bell_ring },
    hide: { label: "Hide", marked_label: "Unhide", icon_name: :eye_off, marked_icon_name: :eye }
  }.freeze

  prop :record, ActiveRecord::Base
  prop :summary, _Nilable(Engagements::Summary)
  prop :bar_id, _Nilable(String)

  def view_template
    engagement_bar = dom_id(@record, :action_bar)
    nav(class: "action-bar", id: @bar_id || engagement_bar,
      data: { engagement_bar: engagement_bar },
      aria: { label: "Actions for #{@record.engageable_label}" }) do
      offered_actions.each { |kind, look| engagement_action(kind, **look) }
      share_action
    end
  end

  private

  def offered_actions
    ACTIONS.slice(*Engagements.kinds_for(@record.class.polymorphic_name).map(&:to_sym))
  end

  def engagement_action(kind, label:, marked_label:, icon_name:, marked_icon_name:)
    if current_voter
      toggle_button(kind, label: label, marked_label: marked_label, icon_name: icon_name, marked_icon_name: marked_icon_name)
    else
      link_to new_voter_session_path, class: "action-button action-#{kind}", title: "Sign in to #{label.downcase}" do
        action_content(kind, label, icon_name)
      end
    end
  end

  def toggle_button(kind, label:, marked_label:, icon_name:, marked_icon_name:)
    engagement = summary.engagement(@record, kind)

    if engagement
      button_to Engagements::Engine.routes.url_helpers.engagement_path(engagement), method: :delete, class: "action-button action-#{kind} marked",
        form_class: "action-form", aria: { pressed: true } do
        action_content(kind, marked_label, marked_icon_name)
      end
    else
      button_to Engagements::Engine.routes.url_helpers.engagements_path, params: { engageable_type: @record.class.polymorphic_name, engageable_id: @record.id, kind: kind },
        class: "action-button action-#{kind}", form_class: "action-form", aria: { pressed: false } do
        action_content(kind, label, icon_name)
      end
    end
  end

  def action_content(kind, label, icon_name)
    icon(icon_name)
    span(class: "action-label") { label }
    count = summary.count(@record, kind) if Engagements.public_kinds.include?(kind.to_s)
    span(class: "action-count") { count.to_s } if count&.positive?
  end

  def share_action
    button(type: "button", class: "action-button action-share",
      data: { controller: "share", action: "share#share", share_url_value: engageable_url(@record), share_title_value: @record.engageable_label,
        share_target_type_value: @record.model_name.singular, share_target_id_value: @record.id }) do
      icon(:share_2)
      span(class: "action-label") { "Share" }
      span(class: "action-status", role: "status", data: { share_target: "status" })
    end
  end

  def summary
    @summary ||= Engagements::Summary.new([ @record ], current_voter)
  end
end
