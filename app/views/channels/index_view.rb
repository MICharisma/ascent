# frozen_string_literal: true

class Views::Channels::IndexView < Views::ApplicationView
  prop :channels, ActiveRecord::Relation
  prop :pagy, _Nilable(Pagy)
  prop :review_status, _Nilable(String)

  def view_template
    IndexPage(
      title: "Channel reviews",
      records: @channels,
      pagy: @pagy,
      noun: "channel",
      frame: "channels-list",
      eyebrow: "Moderation",
      tabs: method(:review_tabs),
      lede: "Review candidate, campaign, and organization social account links. Approved channels appear as official channels on profiles.",
      empty_title: "No channels to review",
      empty_text: "No social account links match this queue."
    ) do |channel|
      li(class: "list-row", id: dom_id(channel)) do
        div(class: "list-row-main") do
          if channel.url.present?
            a(href: channel.url, target: "_blank", rel: "nofollow noopener noreferrer", class: "list-row-title") { channel.name }
          else
            span(class: "list-row-title") { channel.name }
          end
          span(class: "list-row-meta") { owner_meta(channel) }
        end
        div(class: "list-row-badges") do
          span(class: "row-badge") { channel.review_status.capitalize }
          span(class: "row-badge") { "Official" } if channel.official?
          review_button(channel, "Approve", "approved") unless channel.review_status == "approved" && channel.official?
          review_button(channel, "Reject", "rejected") unless channel.review_status == "rejected"
        end
      end
    end
  end

  private

  def review_tabs
    nav(class: "listing-tabs", aria: { label: "Channel review status" }) do
      [ nil, *Channel::REVIEW_STATUSES ].each do |status|
        current = @review_status == status
        link_to status&.capitalize || "All", channels_path(review_status: status),
          class: "listing-tab#{" is-current" if current}", aria: { current: ("page" if current) }
      end
    end
  end

  def review_button(channel, label, status)
    page = @pagy.page
    page -= 1 if page > 1 && @channels.size == 1 && @review_status && status != @review_status
    button_to label, channel_path(channel), method: :patch, class: "secondary",
      params: { review_status: status, queue: @review_status, page: (page if page > 1) }.compact,
      form: { data: { turbo_frame: "channels-list", turbo_action: "replace" } }
  end

  def owner_meta(channel)
    parts = []
    parts << case channel.owner
    when Candidacy
      "#{channel.owner.citizen.display_name} (Candidacy)"
    when Citizen
      channel.owner.display_name
    when Organization
      channel.owner.name
    else
      "Unassigned"
    end
    parts << channel.url if channel.url.present?
    parts << "Reviewed by #{channel.reviewed_by.full_name}" if channel.reviewed_by
    parts.join(" · ")
  end
end
