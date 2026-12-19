# frozen_string_literal: true

class Views::Components::AdminCard < Views::ApplicationView
  prop :record, ActiveRecord::Base
  prop :show_path, _Nilable(String)

  def view_template
    return unless current_voter&.admin?

    SideCard(heading: "Admin", modifier: "admin-card") do
      Ui::ResourceActions(resource: @record, show_path: @show_path)
      yield if block_given?
    end
  end
end
