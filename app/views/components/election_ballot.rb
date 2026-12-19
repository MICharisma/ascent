# frozen_string_literal: true

class Views::Components::ElectionBallot < Views::ApplicationView
  CONTEST_LIMIT = 10
  CANDIDATE_NAME_LIMIT = 9

  prop :election, Election
  prop :mode, String
  prop :contests, Array

  # The ballot sheet: numbered contests, the first ten open, the rest folded away.
  def view_template
    section(class: "ballot-sheet", id: "election-ballot", aria: { label: "The ballot" }) do
      div(class: "ballot-sheet-head") do
        h2(class: "ballot-sheet-title") { "The ballot" }
        span(class: "ballot-sheet-meta") { "#{pluralize(contests.size, "contest")} · in printed order, federal to local" }
      end
      if contests.empty?
        p(class: "card-text ballot-sheet-empty") { "No races have been added to this election yet." }
      else
        ol(class: "contest-list") { contests.first(CONTEST_LIMIT).each_with_index { |contest, index| contest_row(contest, index) } }
        more_contests if contests.size > CONTEST_LIMIT
      end
      progress_key if progress.any?
    end
  end

  private

  attr_reader :mode, :contests

  def progress
    @progress ||= current_voter ? current_voter.mountain_progress(@election.races) : {}
  end

  def more_contests
    details(class: "more-contests") do
      summary(class: "more-contests-toggle") { "Show #{pluralize(contests.size - CONTEST_LIMIT, "more contest")}" }
      ol(class: "contest-list", start: CONTEST_LIMIT + 1) do
        contests.drop(CONTEST_LIMIT).each_with_index { |contest, index| contest_row(contest, index + CONTEST_LIMIT) }
      end
    end
  end

  def contest_row(contest, index)
    (level, title), contest_races = contest
    li(class: "contest") do
      span(class: "contest-number") { (index + 1).to_s.rjust(2, "0") }
      div(class: "contest-body") do
        div(class: "contest-head") do
          h3(class: "contest-title") { title }
          span(class: "contest-level") { level }
          span(class: "contest-meta") { contest_meta(contest_races) }
        end
        contest_races.one? ? single_seat(contest_races.first) : seat_chips(contest_races)
      end
    end
  end

  def contest_meta(contest_races)
    candidates = contest_races.sum { it.candidacies.size }
    [ (pluralize(contest_races.size, "seat") if contest_races.many?), pluralize(candidates, "candidate") ].compact.join(" · ")
  end

  # One seat: its candidates as a bulleted list in up to three columns, with icon actions at the right edge.
  def single_seat(race)
    div(class: "contest-single") do
      candidate_list(race)
      div(class: "contest-actions") do
        progress_chip(race)
        results_action(race) if voted?(race)
        mountain_action(race) if rateable?
      end
    end
  end

  def ballot_candidacies(race)
    race.candidacies.reject(&:primary_candidacy_id)
  end

  def candidate_list(race)
    candidacies = ballot_candidacies(race)
    return p(class: "contest-candidates") { "No candidates yet" } if candidacies.empty?

    ul(class: "candidate-list") do
      candidacies.first(CANDIDATE_NAME_LIMIT).each { |candidacy| li(class: "candidate-item") { candidate_button(candidacy) } }
      li(class: "candidate-item candidate-more") { "and #{candidacies.size - CANDIDATE_NAME_LIMIT} more" } if candidacies.size > CANDIDATE_NAME_LIMIT
    end
  end

  # A name opens its card in a popover; the card loads the first time it is shown.
  def candidate_button(candidacy)
    button(type: "button", class: "candidate-name", popovertarget: candidate_popover_id(candidacy)) { CitizenName(citizen: candidacy.citizen) }
    div(id: candidate_popover_id(candidacy), popover: "auto", class: "candidate-popover") do
      turbo_frame_tag(dom_id(candidacy, :card), src: candidacy_card_path(candidacy), loading: "lazy", target: "_top") do
        p(class: "candidate-card-loading") { "Loading #{candidacy.citizen.display_name}…" }
      end
    end
  end

  def candidate_names(race)
    names = ballot_candidacies(race).map { it.citizen.display_name }
    names.any? ? names.join(", ") : "No candidates yet"
  end

  def results_action(race)
    link_to race_results_path(race), class: "icon-action", aria: { label: "Results for #{race.office.name}" }, title: "Results" do
      icon(:chart_column)
    end
  end

  def mountain_action(race)
    label = cta_text(race)
    link_to edit_mountain_path(race), class: "icon-action icon-action-primary", aria: { label: "#{label}: #{race.office.name}" }, title: label do
      icon(mountain_icon(race))
    end
  end

  def mountain_icon(race)
    return :history if mode == "historical" && !progress[race.id]

    { "saved" => :mountain, "started" => :pencil }.fetch(progress[race.id]) { mode == "pretend" ? :compass : :mountain }
  end

  # Results appear only once someone has saved a mountain for the race.
  def voted?(race)
    @voted_race_ids ||= @election.races.with_mountains.ids.to_set
    @voted_race_ids.include?(race.id)
  end

  def seat_chips(contest_races)
    ul(class: "seat-chips") do
      contest_races.sort_by { seat_order(it) }.each_with_index do |race, index|
        label = seat_label(race) || "Seat #{index + 1}"
        li do
          link_to edit_mountain_path(race), class: "seat-chip seat-chip-#{progress.fetch(race.id, "untouched")}",
            title: "#{label}: #{candidate_names(race)}" do
            span(class: "seat-chip-label") { label }
            span(class: "seat-chip-count") { race.candidacies.size.to_s }
          end
        end
      end
    end
  end

  # Seats in natural order, so Group 7 comes before Group 13.
  def seat_order(race)
    label = seat_label(race).to_s
    [ label.gsub(/\d+/, ""), label[/\d+/].to_i, race.id ]
  end

  # A seat reads as its code ("District 3"), or its district when the office sits below the election;
  # nil leaves it to be numbered.
  def seat_label(race)
    office = race.office
    office.seat_label || (office.jurisdiction.name unless office.jurisdiction_id == @election.jurisdiction_id)
  end

  def progress_chip(race)
    state = progress[race.id]
    span(class: "state-chip state-chip-#{state}") { state.humanize } if state
  end

  def progress_key
    div(class: "progress-key") do
      span(class: "seat-chip seat-chip-saved key-swatch") { "Saved" }
      span(class: "seat-chip seat-chip-started key-swatch") { "Started" }
      span(class: "seat-chip seat-chip-untouched key-swatch") { "Not started" }
    end
  end

  def rateable?
    @election.open_to_rating? || mode == "historical"
  end

  def cta_text(race)
    case progress[race.id]
    when "saved" then "Open mountain"
    when "started" then "Keep going"
    else { "ballot" => "Build your mountain", "pretend" => "Pretend vote", "mock" => "Build your mountain", "historical" => "Replay" }.fetch(mode)
    end
  end
end
