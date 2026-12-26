# frozen_string_literal: true

class Views::Pages::FaqView < Views::Pages::StoryPage
  def view_template
    story "faq-page" do
      render Views::SiteGuide.new
      hero = @page.fetch(:hero)
      section(class: "story-hero") do
        p(class: "story-kicker") { hero.fetch(:kicker) }
        h2(class: "story-title") { hero.fetch(:title) }
        p(class: "story-lead") { hero.fetch(:lead).squish }
        StoryActions(actions: hero.fetch(:actions))
      end
      @page.fetch(:sections).each do |content|
        case content.fetch(:type)
        when "faq" then questions content
        when "prose" then prose content
        when "code" then code_sample content
        when "callout" then callout content
        else raise ArgumentError, "Unknown section type: #{content[:type]}"
        end
      end
    end
  end

  private

  def questions(content)
    story_section(content) do
      div(class: "story-card-grid") do
        content.fetch(:items).each do |item|
          card item.fetch(:question), item.fetch(:answer).squish, subtle: content[:surface] == "band"
        end
      end
    end
  end

  def code_sample(section)
    section(class: "story-section") do
      article(class: "story-code-block") do
        if section[:filename]
          p(class: "story-code-filename") { section.fetch(:filename) }
        end
        pre(class: "story-code") do
          code(class: "language-#{section.fetch(:language, "text")}") { section.fetch(:body) }
        end
      end
    end
  end
end
