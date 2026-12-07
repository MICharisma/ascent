# frozen_string_literal: true

class AddUniqueTitleIndexToTopics < ActiveRecord::Migration[8.1]
  def change
    add_index :topics, "lower(title)", unique: true, name: "index_topics_on_lower_title"
  end
end
