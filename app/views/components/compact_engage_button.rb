# frozen_string_literal: true

# The engagements gem's compact button for a record in a list: one round button that opens to the kinds
# its model offers, with a colored quarter for each kind already marked. Lists pass one Engagements::Summary
# for every row so the page loads marks and counts once.
#   CompactEngageButton(record: office, summary: engagements)
class Views::Components::CompactEngageButton < Views::ApplicationView
  prop :record, ActiveRecord::Base
  prop :summary, Engagements::Summary

  def view_template
    div(class: "compact-engage") do
      render Engagements::RadialMenu.new(record: @record, actor: current_voter, summary: @summary)
    end
  end
end
