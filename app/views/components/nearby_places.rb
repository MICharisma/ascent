# frozen_string_literal: true

class Views::Components::NearbyPlaces < Views::ApplicationView
  prop :heading, String
  prop :places, Array

  def view_template
    return if @places.empty?

    SideCard(heading: @heading) do
      ul(class: "nearby-list") do
        @places.each { |place| li { link_to place.name, place, class: "text-link" } }
      end
      yield if block_given?
    end
  end
end
