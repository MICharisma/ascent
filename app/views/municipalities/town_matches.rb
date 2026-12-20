# frozen_string_literal: true

class Views::Municipalities::TownMatches < Views::ApplicationView
  prop :towns, Array
  prop :query, String

  def view_template
    turbo_frame_tag "town-matches" do
      if @towns.empty?
        p(class: "place-section-subtitle", data: { query: @query }) { "No matching cities or towns." }
      else
        ul(class: "list-rows", data: { controller: "reveal", query: @query }) do
          @towns.each { |town| ListRow(record: town, title: town.name, meta: town.distinct_county&.name) }
        end
      end
    end
  end
end
