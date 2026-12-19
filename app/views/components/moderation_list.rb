# frozen_string_literal: true

class Views::Components::ModerationList < Views::ApplicationView
  prop :items, _Union(Array, ActiveRecord::Relation)
  prop :empty_title, String
  prop :empty_text, String

  def view_template(&row)
    if @items.any?
      ul(class: "list-rows") { @items.each(&row) }
    else
      section(class: "index-empty") do
        h2(class: "card-title") { @empty_title }
        p(class: "card-text") { @empty_text }
      end
    end
  end
end
