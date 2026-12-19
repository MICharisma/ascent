# frozen_string_literal: true

class Views::Mountains::RaceCard < Views::ApplicationView
  prop :race, Race

  def view_template
    article(class: "mountain-race-card", data: { mode: @race.election.mode }) do
      race_heading
      election_details
      mountain_activity
      actions
    end
  end

  private

  def race_heading
    div(class: "mountain-race-card-body") do
      div(class: "mountain-race-card-top") do
        span(class: "mountain-race-mode") { mode_label }
        span(class: "mountain-race-year") { @race.year.year.to_s }
      end
      h2(class: "mountain-race-title") do
        link_to @race.office.name, mountain_path(@race)
      end
      p(class: "mountain-race-election") { @race.election.name }
    end
  end

  def mode_label
    { "mock" => "Mock election", "historical" => "Historical replay" }.fetch(@race.election.mode, "Election")
  end

  def election_details
    div(class: "mountain-race-details") do
      time(datetime: @race.election_date.iso8601) do
        icon(:calendar_days)
        plain @race.election_date.strftime("%b %-d, %Y")
      end
      span do
        icon(:users_round)
        plain pluralize(@race.mountain_candidate_count, "candidate")
      end
    end
  end

  def mountain_activity
    div(class: "mountain-race-details") do
      span { pluralize(@race.saved_mountain_count, "saved mountain") }
      span { "#{pluralize(@race.recent_mountain_count, "voter")} active in the last 7 days" }
      span { "National prominence" } if @race.nationally_prominent
    end
  end

  def actions
    div(class: "mountain-race-actions") do
      link_to mountain_path(@race), class: "mountain-race-link" do
        span { "View Mountain" }
        icon(:arrow_up_right)
      end
      SimulateMountain(race: @race, placement: :mountain_card)
    end
  end
end
