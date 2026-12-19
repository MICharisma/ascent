# frozen_string_literal: true

class Views::Components::RecordColumns < Views::ApplicationView
  def view_template
    div(class: "place-layout") { yield self }
  end

  def primary(&)
    div(class: "place-main", &)
  end

  def sidebar(label, &)
    aside(class: "place-aside", aria: { label: label }, &)
  end
end
