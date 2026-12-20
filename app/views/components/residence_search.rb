# frozen_string_literal: true

class Views::Components::ResidenceSearch < Views::ApplicationView
  prop :path, String
  prop :id, String
  prop :frame, _Nilable(String)
  prop :placeholder, String
  prop :query, String
  prop :places, Array

  def view_template(&action)
    search_form
    return if @query.blank?

    if @places.empty?
      p(class: "card-text") { "No city, town or county matches “#{@query}”." }
    else
      ul(class: "claim-places") { @places.each { |place| result(place, &action) } }
    end
  end

  private

  def search_form
    data = { turbo_frame: @frame, turbo_action: "advance" } if @frame
    form(action: @path, method: "get", role: "search", class: "place-search", data: data) do
      label(for: @id, class: "place-search-label") { "City, town or county" }
      div(class: "place-search-row") do
        input(id: @id, type: "search", name: "q", value: @query, placeholder: @placeholder, class: "place-search-input")
        button(type: "submit", class: "pill-button") { "Search" }
      end
    end
  end

  def result(place)
    li(class: "claim-place") do
      div(class: "claim-place-text") do
        strong { place.name }
        span(class: "claim-place-meta") { place.place_description }
      end
      yield place
    end
  end
end
