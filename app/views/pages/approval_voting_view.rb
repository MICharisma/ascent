# frozen_string_literal: true

class Views::Pages::ApprovalVotingView < Views::Pages::StoryPage
  def view_template
    story "approval-voting-page" do
      StoryHero(hero: @page.fetch(:hero))
      @page.fetch(:sections).each do |content|
        case content.fetch(:type)
        when "cards" then cards content
        when "prose" then prose content
        when "callout" then callout content
        else raise ArgumentError, "Unknown section type: #{content[:type]}"
        end
      end
    end
  end
end
