# frozen_string_literal: true

class Views::Components::StoryRaces < Views::ApplicationView
  prop :races, ActiveRecord::Relation
  prop :content, Hash

  def view_template
    if @races.any?
      div(class: "story-election-grid") { @races.each { |race| preview race } }
    else
      browse_links
    end
  end

  private

  def preview(race)
    article(class: "story-election-card") do
      p(class: "story-election-context") { race.office.name }
      h3(class: "story-election-title") { race.election.name }
      div(class: "story-card-actions") do
        link_to @content.fetch(:mountain_link), mountain_path(race), class: "btn-primary"
        link_to @content.fetch(:race_link), race_path(race), class: "btn-secondary" if @content.key?(:race_link)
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
