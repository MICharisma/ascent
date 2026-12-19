# frozen_string_literal: true

class Views::Pages::GlossaryView < Views::Pages::StoryPage
  def view_template
    story "glossary-page" do
      StoryHero(hero: @page.fetch(:hero))
      flow_cards @page.fetch(:flow)
      @page.fetch(:sections).each { |content| definitions content }
    end
  end

  private

  def flow_cards(flow)
    story_section(flow, band: true) do
      div(class: "story-card-grid") do
        flow.fetch(:items).each do |item|
          article(class: "story-card story-card-subtle") do
            p(class: "story-section-kicker") { item.fetch(:title) }
            h3(class: "story-card-title") { item.fetch(:chain) }
            p(class: "story-card-copy") { item.fetch(:copy) }
          end
        end
      end
    end
  end

  def definitions(content)
    story_section(content) do
      div(class: "story-card-grid") do
        content.fetch(:entries).each { |entry| card entry.fetch(:term), entry.fetch(:definition) }
      end
    end
  end
end
