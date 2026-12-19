# frozen_string_literal: true

# An election's page, built around two things only an election has: a date and a ballot. The date is a
# stub with a countdown strip of the days left; the ballot is a numbered sheet of contests in printed
# order, where offices with several seats collapse into seat chips that show the voter's own progress.
class Views::Elections::ShowView < Views::ApplicationView
  prop :election, Election

  def view_template
    page_meta noindex: true if @election.is_mock
    div(class: "election-page", id: dom_id(@election, :show)) do
      election_strip
      election_hero
      div(class: "election-layout") do
        ElectionBallot(election: @election, mode: mode, contests: contests)
        aside(class: "election-aside", aria: { label: "About this election" }) do
          at_a_glance
          where_held
          before_and_after
          AdminCard(record: @election) do
            scaffold_new_resource_link "Add a race", new_race_path(election_id: @election.id), record: Race
          end
        end
      end
    end
  end

  private

  def mode
    @mode ||= if @election.mode != "real" then @election.mode
    elsif current_voter&.lives_in?(@election.jurisdiction) then "ballot"
    else "pretend"
    end
  end

  def place
    @election.jurisdiction.jurisdictionable
  end

  def contests
    @contests ||= @election.contests
  end

  def election_strip
    labels = {
      "ballot" => [ "Your ballot", "You live in #{place.name}; these races are yours to vote in" ],
      "pretend" => [ "Pretend vote", "You don't live in #{place.name}. Mountains you build here count with visitors" ],
      "mock" => [ "Mock election", "Invented candidates#{" · made by #{@election.creator.first_name}" if @election.creator}" ],
      "historical" => [ "Historical · #{@election.election_date.year}", "This election is over; replay its races with approval" ]
    }
    label, text = labels.fetch(mode)
    ModeBanner(mode: mode, label: label, text: text) do
      span(class: "mode-strip-note") { "Not a real race" } if mode == "mock"
    end
  end

  # Hero: the name and one action on the left, the date stub and countdown on the right.
  def election_hero
    section(class: "election-hero") do
      PageHeader(title: @election.name, trail: [ [ "Elections", elections_path ], [ place.name, place ] ],
        eyebrow: [ @election.kind&.humanize, "election", place.name ].compact.join(" · "), lede: lede, record: @election,
        modifier: "election-hero-text") do
        primary_action
        remove_mock_action
      end
      ElectionCountdown(election: @election)
    end
  end

  def lede
    seats = @election.races.size
    [
      "#{pluralize(contests.size, "contest")} across #{pluralize(seats, "seat")}, with #{pluralize(candidate_count, "candidate")}.",
      @election.description.presence
    ].compact.join(" ")
  end

  def primary_action
    if !current_voter
      PillLink(label: "Sign in to build a mountain", path: new_voter_session_path)
    elsif mode == "ballot" && @election.open_to_rating?
      PillLink(label: "Open my ballot", path: ballot_path, icon: :map_pin)
    elsif @election.open_to_rating? || mode == "historical"
      link_to "#election-ballot", class: "pill-button pill-button-summit" do
        icon(mode == "historical" ? :clock : :compass)
        plain({ "pretend" => "Pretend vote here", "mock" => "Build your mountains", "historical" => "Replay with approval" }.fetch(mode, "See the ballot"))
      end
    else
      PillLink(label: "See the ballot", path: "#election-ballot", variant: "outline")
    end
  end

  def remove_mock_action
    return unless @election.is_mock && allowed_to?(:destroy?, @election, with: MockElectionPolicy, context: { voter: current_voter })

    button_to "Remove mock election", mock_election_path(@election), method: :delete, class: "pill-button pill-button-ghost",
      form_class: "inline-form", data: { turbo_confirm: "Remove this mock election and its invented candidates?" }
  end

  def candidate_count
    @candidate_count ||= contests.sum { |_, contest_races| contest_races.sum { it.candidacies.size } }
  end

  def at_a_glance
    SideCard(heading: "At a glance") do
      dl(class: "place-facts-list") do
        glance_row("Contests", contests.size)
        glance_row("Seats", @election.races.size)
        glance_row("Candidates", candidate_count)
        glance_row("Mountains built", @election.mountain_count)
        glance_row("Voters taking part", @election.participant_count)
      end
    end
  end

  def glance_row(label, value)
    FactRow(label: label, value_class: "glance-value") { delimited(value) }
  end

  def where_held
    SideCard(heading: "Where") do
      dl(class: "place-facts-list") do
        FactRow(label: place.class.model_name.human) { link_to place.name, place, class: "text-link" }
        FactRow(label: "Year") { link_to @election.year.name.to_s, @election.year, class: "text-link" }
      end
    end
  end

  def before_and_after
    previous = @election.previous_in_jurisdiction
    following = @election.next_in_jurisdiction
    return unless previous || following

    SideCard(heading: "Before and after in #{place.name}") do
      ul(class: "sibling-elections") do
        sibling_election("Before", previous) if previous
        sibling_election("After", following) if following
      end
    end
  end

  def sibling_election(label, election)
    li(class: "sibling-election") do
      span(class: "sibling-label") { "#{label} · #{election.election_date.strftime("%b %-d, %Y")}" }
      link_to election.name, election, class: "text-link"
    end
  end
end
