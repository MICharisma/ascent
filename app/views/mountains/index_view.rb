# frozen_string_literal: true

class Views::Mountains::IndexView < Views::ApplicationView
  prop :races, ActiveRecord::Relation
  prop :pagy, _Nilable(Pagy)

  def view_template
    page_meta title: "Mountain demo",
      description: "Pick a race and draw your mountain: favorites on top, then raise your baseline to see who your approval ballot supports."
    div(class: "mountain-index") do
      introduction
      ResultsFrame(frame: "mountains-list", count: @pagy&.count || @races.size) do
        if @races.any?
          race_grid
          Pagination(pagy: @pagy, noun: "races")
        else
          empty_state
        end
      end
    end
  end

  private

  def introduction
    h1(class: "page-title") { "Mountain Visualizations" }

    p(class: "page-description") do
      "Explore races with more saved mountains, more activity in the last seven days, " \
      "and national prominence. Federal offices and governors receive a boost."
    end
  end

  def race_grid
    div(class: "mountain-race-grid") do
      @races.each { |race| RaceCard(race: race) }
    end
  end

  def empty_state
    div(class: "mountain-empty-state") do
      h2(class: "subsection-title") { "No active races are ready for the mountain interface." }
      p(class: "content-text") do
        "Races need at least two candidates still on the ballot to appear here. Browse all races to find another contest."
      end
      div(class: "election-actions") do
        link_to "Browse Races", races_path, class: "btn-secondary"
        link_to "Project Overview", root_path, class: "btn-tertiary"
      end
    end
  end
end
