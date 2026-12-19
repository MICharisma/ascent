# frozen_string_literal: true

class Views::Components::ElectionCountdown < Views::ApplicationView
  DAY_CELL_LIMIT = 45

  prop :election, Election

  def view_template
    date = @election.election_date
    div(class: "date-stub") do
      div(class: "date-stub-top") do
        span(class: "date-stub-month") { date.strftime("%b") }
        span(class: "date-stub-day") { date.strftime("%-d") }
        span(class: "date-stub-weekday") { date.strftime("%A %Y") }
      end
      div(class: "date-stub-bottom") do
        span(class: "date-stub-countdown") { countdown_text }
        countdown_strip if @election.days_until.positive?
        early_voting_note
      end
    end
  end

  private

  def countdown_text
    days = @election.days_until
    if days.positive? then "#{pluralize(days, "day")} to go"
    elsif days.zero? then "Election day is today"
    else "Held #{pluralize(-days, "day")} ago"
    end
  end

  def countdown_strip
    days = @election.days_until
    weekly = days > DAY_CELL_LIMIT
    dates = weekly ? (0..(days / 7)).map { Date.current + it.weeks } : (0..days).map { Date.current + it }
    div(class: "countdown-strip#{" is-weekly" if weekly}", aria: { hidden: true }) do
      dates.each { |date| span(class: "countdown-cell #{cell_state(date, weekly)}", title: date.strftime("%a %b %-d")) }
    end
    span(class: "countdown-scale") { weekly ? "One square per week" : "One square per day" }
  end

  def cell_state(date, weekly)
    if election_day_cell?(date, weekly) then "is-election-day"
    elsif date == Date.current then "is-today"
    elsif early_voting?(date) then "is-early-voting"
    else ""
    end
  end

  # A weekly square holds election day when it falls in the same week.
  def election_day_cell?(date, weekly)
    election_day = @election.election_date
    weekly ? date.cweek == election_day.cweek && date.cwyear == election_day.cwyear : date == election_day
  end

  def early_voting?(date)
    @election.early_voting_starts_on && @election.early_voting_ends_on && date.between?(@election.early_voting_starts_on, @election.early_voting_ends_on)
  end

  def early_voting_note
    return unless @election.early_voting_starts_on || @election.early_voting_ends_on

    span(class: "date-stub-note") do
      "Early voting #{[ @election.early_voting_starts_on, @election.early_voting_ends_on ].map { it&.strftime("%b %-d") || "TBD" }.join(" – ")}"
    end
  end
end
