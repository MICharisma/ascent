# frozen_string_literal: true

# Lab scenarios live in db/oaken, apart from the catalog seeders in db/seeds.
if defined?(Oaken)
  Rails.application.config.after_initialize do
    Oaken.loader.lookup_paths.replace([ Rails.root.join("db/oaken").to_s ])
  end
end
