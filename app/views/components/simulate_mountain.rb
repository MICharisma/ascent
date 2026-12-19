# frozen_string_literal: true

class Views::Components::SimulateMountain < Views::ApplicationView
  prop :race, Race
  prop :placement, Symbol

  def view_template
    return unless @race.mock? && can_simulate_mountains?

    case @placement
    when :race_row
      icon_button
    when :race_page
      simulation_button "Simulate data", form_class: "resource-action-form"
    when :mountain_card
      simulation_button "Simulate Data", form_class: "mountain-race-simulate"
    when :empty_mountain
      link_to simulate_mountain_path(@race), data: { turbo_method: :post }, class: "resource-action resource-action-simulate" do
        action_label "Simulate Data"
      end
    end
  end

  private

  def icon_button
    button_to simulate_mountain_path(@race), method: :post, class: "icon-action list-row-action",
      form_class: "inline-form", aria: { label: "Simulate data for #{@race.office.name}" }, title: "Simulate data" do
      Ui::ActionIcon(kind: :simulate)
    end
  end

  def simulation_button(label, form_class:)
    button_to simulate_mountain_path(@race), method: :post, class: "resource-action resource-action-simulate", form_class: form_class do
      action_label label
    end
  end

  def action_label(label)
    Ui::ActionIcon(kind: :simulate)
    span { label }
  end
end
