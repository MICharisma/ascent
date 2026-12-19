# frozen_string_literal: true

class Views::Pages::FaqView < Views::Pages::StoryPage
  def view_template
    story "faq-page" do
      StoryHero(hero: @page.fetch(:hero))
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
