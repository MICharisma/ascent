# frozen_string_literal: true

class Views::Components::ModerationRow < Views::ApplicationView
  prop :record, ActiveRecord::Base
  prop :title, String
  prop :description, String
  prop :path, String

  def view_template
    li(class: "list-row", id: dom_id(@record)) do
      div(class: "list-row-main") do
        span(class: "list-row-title") { @title }
        span(class: "list-row-meta") { @description }
      end
      div(class: "list-row-badges") { yield self }
    end
  end

  def action(label, **params)
    button_to label, @path, method: :patch, params: params, class: "secondary"
  end
end
