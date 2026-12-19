# frozen_string_literal: true

class Views::Pages::HomeView < Views::Pages::StoryPage
  prop :active_races, ActiveRecord::Relation
  prop :metrics, Hash

  def view_template
    story "home-page" do
      introduction @page.fetch(:hero)
      metrics
      cards @page.fetch(:pillars)
      cards @page.fetch(:trust), band: true, compact: true
      active_races @page.fetch(:active_races)
    end
  end

  private

  def introduction(hero)
    StoryHero(hero: hero) do
      link_to hero.fetch(:mountains_link), mountains_path, class: "btn-primary"
      link_to hero.fetch(:approval_voting_link), approval_voting_path, class: "btn-secondary"
      link_to hero.fetch(:supporters_link), supporters_path, class: "btn-tertiary"
    end
  end

  def metrics
    section(class: "story-section") do
      div(class: "story-metric-grid") do
        @metrics.each do |metric_key, value|
          article(class: "story-metric-card") do
            p(class: "story-metric-value") { value.to_s }
            p(class: "story-metric-label") { @page.fetch(:metrics).fetch(metric_key) }
          end
        end
      end
    end
  end

  def active_races(content)
    story_section(content) { StoryRaces(races: @active_races, content: content) }
  end
end
