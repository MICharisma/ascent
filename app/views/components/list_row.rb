# frozen_string_literal: true

# One record in a list: its icon, its title as the link, a line or two about it, chips, and a chevron.
# The whole row opens the record; anything the block draws in the trailing slot stays clickable on its own.
#   ListRow(record: race, title: race.office.name, meta: "Nov 3, 2026 · 4 candidates") { StatusChip(status: race.status) }
# On an IndexPage, a record visitors can save or follow also gets the compact engagement button.
# A signed-in voter can drag a row a slate can hold into the slate builder tray while a slate is active.
class Views::Components::ListRow < Views::ApplicationView
  prop :record, ActiveRecord::Base
  prop :title, String
  prop :path, _Nilable(String)
  prop :meta, _Nilable(String)
  prop :detail, _Nilable(String)
  prop :modifier, _Nilable(String)

  def view_template(&badges)
    li(class: [ "list-row", @modifier ].compact.join(" "), id: dom_id(@record, :list_item), data: { reveal_target: "item", **slate_drag_data }) do
      span(class: "list-row-icon") { entity_icon(@record) }
      div(class: "list-row-main") do
        link_to @title, @path || @record, class: "list-row-title", style: "view-transition-name: #{dom_id(@record, :title)}"
        span(class: "list-row-meta") { @meta } if @meta
        span(class: "list-row-detail") { @detail } if @detail
      end
      div(class: "list-row-badges", &badges) if badges
      CompactEngageButton(record: @record, summary: engagements) if engageable?
      span(class: "list-row-chevron") { icon(:chevron_right) }
    end
  end

  private

  def engagements
    context[:engagements]
  end

  def slate_drag_data
    return {} unless current_voter && TierLists.content_source_for(@record.class)

    view_context.tier_lists_draggable_data(@record)
  end

  def engageable?
    engagements && Engagements.kinds_for(@record.class.polymorphic_name).any?
  end
end
