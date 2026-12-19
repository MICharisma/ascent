# frozen_string_literal: true

class Views::Components::StoryRaces < Views::ApplicationView
  prop :races, ActiveRecord::Relation
  prop :content, Hash
  prop :inline, _Boolean, default: false

  def view_template
    if @races.any?
      div(class: "story-election-grid") { @races.each { |race| preview race } }
    elsif @inline
      browse_links
    else
      article(class: "story-callout") do
        h3(class: "story-callout-title") { @content.fetch(:empty).fetch(:title) }
        p(class: "story-callout-copy") { @content.fetch(:empty).fetch(:copy).squish }
        browse_links
      end
    end
  end

  private

  def preview(race)
    article(class: ["story-election-card", ("story-election-card-inline" if @inline)].compact.join(" ")) do
      p(class: "story-election-context") { race.office.name }
      h3(class: "story-election-title") { race.election.name }
      p(class: "story-election-summary") { race.description.presence || race.election.description } unless @inline
      div(class: "story-card-actions") do
        link_to @content.fetch(:mountain_link), mountain_path(race), class: "btn-primary"
        link_to @content.fetch(:race_link), race_path(race), class: "btn-secondary" unless @inline
      end
    end
  end

  def browse_links
    empty = @content.fetch(:empty)
    div(class: "story-card-actions") do
      link_to empty.fetch(:elections_link), elections_path, class: "btn-secondary"
      link_to empty.fetch(:jurisdictions_link), countries_path, class: "btn-tertiary"
    end
  end
end
