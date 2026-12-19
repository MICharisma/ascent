# frozen_string_literal: true

class Views::Pages::StoryPage < Views::ApplicationView
  prop :page, Hash

  private

  def story(modifier, &)
    page_meta(**@page.fetch(:meta))
    div(class: "story-page #{modifier}", &)
  end

  def story_section(content, band: content[:surface] == "band")
    section(class: band ? "story-band" : "story-section") do
      div(class: "story-section-heading") do
        p(class: "story-section-kicker") { content.fetch(:kicker) }
        h2(class: "story-section-title") { content.fetch(:title) }
      end
      yield
    end
  end

  def cards(content, band: content[:surface] == "band", compact: content[:layout] == "compact", subtle: band)
    story_section(content, band: band) do
      grid = compact ? "story-card-grid story-card-grid-compact" : "story-card-grid"
      div(class: grid) do
        content.fetch(:items).each do |item|
          card item.fetch(:title), item.fetch(:copy).squish, subtle: subtle
        end
      end
    end
  end

  def card(title, copy, subtle: false)
    article(class: subtle ? "story-card story-card-subtle" : "story-card") do
      h3(class: "story-card-title") { title }
      p(class: "story-card-copy") { copy }
    end
  end

  def prose(content)
    story_section(content) do
      div(class: "story-prose") do
        content.fetch(:paragraphs).each { |paragraph| p { paragraph.squish } }
      end
    end
  end

  def callout(content, copy: content.fetch(:copy).squish)
    section(class: "story-section") do
      article(class: "story-callout") do
        h2(class: "story-callout-title") { content.fetch(:title) }
        p(class: "story-callout-copy") { copy }
        StoryActions(actions: content.fetch(:actions), wrapper: "story-card-actions") if content[:actions].present?
        yield if block_given?
      end
    end
  end
end
