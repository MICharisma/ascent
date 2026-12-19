# frozen_string_literal: true

class Views::Components::StoryActions < Views::ApplicationView
  prop :actions, Array
  prop :wrapper, String, default: "story-actions"

  def view_template
    div(class: @wrapper) { @actions.each { |action| action_link action } }
  end

  private

  def action_link(action)
    css = "btn-#{action.fetch(:style)}"
    if action[:url]
      a(href: action.fetch(:url), class: css, target: "_blank", rel: "noopener noreferrer") { action.fetch(:text) }
    else
      link_to action.fetch(:text), public_send("#{action.fetch(:path)}_path"), class: css
    end
  end
end
