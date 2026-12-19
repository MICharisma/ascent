# frozen_string_literal: true

class Views::Components::ActionBar < Views::ApplicationView
  include Views::EngageableLinks

  prop :record, ActiveRecord::Base
  prop :summary, _Nilable(Engagements::Summary)
  prop :bar_id, _Nilable(String)

  def view_template
    render VoterActions.new(record: @record, actor: current_voter, summary: @summary, bar_id: @bar_id) do
      share_action
    end
  end

  private

  def share_action
    button(type: "button", class: "action-button action-share",
      data: { controller: "share", action: "share#share", share_url_value: engageable_url(@record), share_title_value: @record.engageable_label,
        share_target_type_value: @record.model_name.singular, share_target_id_value: @record.id }) do
      icon(:share_2)
      span(class: "action-label") { "Share" }
      span(class: "action-status", role: "status", data: { share_target: "status" })
    end
  end

  class VoterActions < ::Engagements::ActionBar
    include Views::Icons

    ICONS = { bookmark: :bookmark, favorite: :heart, follow: :bell, hide: :eye_off }.freeze
    MARKED_ICONS = { bookmark: :bookmark_check, favorite: :heart, follow: :bell_ring, hide: :eye }.freeze

    private

    def bar_class
      "action-bar"
    end

    def button_options(kind, _label, marked, _index)
      { class: "action-button action-#{kind}#{' marked' if marked}", form_class: "action-form", aria: { pressed: marked } }
    end

    def link_options(kind, prompt, _index)
      { class: "action-button action-#{kind}", title: prompt }
    end

    def action_content(kind, label, marked:)
      icon((marked ? MARKED_ICONS : ICONS).fetch(kind))
      span(class: "action-label") { label }
      count = public_count(kind)
      span(class: "action-count") { count } if count.positive?
    end
  end
end
