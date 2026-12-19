# frozen_string_literal: true

class Views::Pages::SupportersView < Views::Pages::StoryPage
  prop :active_races, ActiveRecord::Relation
  prop :metrics, Hash

  def view_template
    story "supporters-page" do
      StoryHero(hero: @page.fetch(:hero), modifier: "story-hero-supporters")
      cards @page.fetch(:funding)
      cards @page.fetch(:values), band: true, compact: true, subtle: false
      support_targets @page.fetch(:support_targets)
      footprint @page.fetch(:footprint)
    end
  end

  private

  def support_targets(content)
    story_section(content) do
      div(class: "story-support-grid") do
        content.fetch(:items).each do |target|
          article(class: "story-support-card") do
            h3(class: "story-card-title") { target.fetch(:title) }
            p(class: "story-card-copy") { target.fetch(:copy).squish }
          end
        end
      end
    end
  end

  def footprint(content)
    callout(content, copy: content.fetch(:copy).squish % @metrics) do
      StoryRaces(races: @active_races, content: content, inline: true)
    end
  end
end
