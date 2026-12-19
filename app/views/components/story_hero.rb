# frozen_string_literal: true

class Views::Components::StoryHero < Views::ApplicationView
  prop :hero, Hash
  prop :modifier, _Nilable(String)

  def view_template(&actions)
    section(class: ["story-hero", @modifier].compact.join(" ")) do
      p(class: "story-kicker") { @hero.fetch(:kicker) }
      h1(class: "story-title") { @hero.fetch(:title) }
      Array(@hero.fetch(:lead)).each { |paragraph| p(class: "story-lead") { paragraph.squish } }

      if actions
        div(class: "story-actions", &actions)
      elsif @hero[:actions].present?
        StoryActions(actions: @hero.fetch(:actions))
      end
    end
  end
end
