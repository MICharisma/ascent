# frozen_string_literal: true

class Views::Pages::VoterHomeView < Views::ApplicationView
  include Phlex::Rails::Helpers::ImageTag

  prop :preview, BallotPreview

  def view_template
    page_meta title: "Home", noindex: true
    view_context.turbo_exempts_page_from_cache
    div(class: "home-page voter-home") do
      welcome
      div(class: "ascent-width voter-directory") do
        ballot_preview if @preview.total.positive?
        explore
      end
    end
  end

  private

  def welcome
    header(class: "voter-summit") do
      div(class: "ascent-width") do
        div(class: "voter-intro") do
          p(class: "ascent-kicker") { "My ballot" }
          h1 do
            plain "Welcome back,"
            whitespace
            em { "#{@preview.ballot.voter.first_name}." }
          end
          next_step
        end
        sunrise
      end
    end
  end

  def next_step
    if @preview.ballot.residences.empty?
      p { "Find the races on your ballot where you live." }
      actions "Set where you live", new_residence_claim_path, :map_pin
    elsif @preview.total.zero?
      p { "No open races where you live right now. Try a pretend vote anywhere." }
      actions "Explore races", ballot_path(anchor: "elsewhere"), :compass
    elsif @preview.saved == @preview.total
      p { "You’ve saved every mountain on your ballot." }
      actions "Review my ballot", ballot_path, :clipboard_check
    else
      race = @preview.races.first
      p do
        plain @preview.state(race) == "started" ? "Continue rating " : "Start with "
        strong { [ race.office.name, race.office.seat_label ].compact_blank.join(", ") }
        plain "."
      end
      actions Views::Ballots::RaceCard::STATES.dig(@preview.state(race), :action), edit_mountain_path(race), :mountain
    end
  end

  def actions(label, path, symbol)
    div(class: "ascent-actions") do
      link_to path, class: "ascent-demo" do
        icon symbol
        plain label
      end
      if path != ballot_path
        link_to ballot_path, class: "ascent-link" do
          plain "My ballot"
          icon :arrow_up_right
        end
      end
    end
  end

  def sunrise
    div(class: "voter-sky", data: { controller: "light-study", light_study_height_value: 29 }) do
      canvas(width: 128, height: 128, aria: { hidden: true })
      image_tag "mountain-dawn.svg", alt: "", width: 1440, height: 720, fetchpriority: "high"
      input(type: "range", min: 0, max: 100, value: 38, hidden: true, aria: { label: "Move the sunlight across the mountains" })
      div(class: "ascent-flight", data: { butterfly_target: "perch" }, aria: { hidden: true }) do
        Butterfly()
      end
    end
  end

  def ballot_preview
    section(class: "voter-races", aria: { labelledby: "ballot-title" }) do
      div(class: "voter-progress") do
        h2(id: "ballot-title") { "Your races" }
        span { "#{@preview.saved} of #{@preview.total} saved" }
      end
      div(class: "ballot-preview") do
        @preview.races.each { race_link it }
      end
      link_to ballot_path, class: "ascent-link" do
        plain "View full ballot"
        icon :arrow_right
      end
    end
  end

  def race_link(race)
    state = @preview.state(race)
    link_to edit_mountain_path(race), class: "voter-race", data: { progress: state } do
      div do
        h3 do
          plain race.office.position.title
          if race.office.seat_label.present?
            whitespace
            span(class: "voter-seat") { race.office.seat_label }
          end
        end
        span(class: "voter-race-meta") do
          plain race.office.jurisdiction.name
          whitespace
          time(datetime: race.election.election_date.iso8601) { race.election.election_date.strftime("%B %-d, %Y") }
        end
      end
      span(class: "voter-race-state") { Views::Ballots::RaceCard::STATES.dig(state, :chip) }
      icon :chevron_right
    end
  end

  def explore
    nav(class: "voter-explore", aria: { labelledby: "explore-title" }) do
      h2(id: "explore-title") { "Explore Ascent" }
      div do
        destination "Explore races", ballot_path(anchor: "elsewhere"), :compass
        destination "Mock election", new_mock_election_path, :flask_conical
        destination "Explore map", map_path, :map
        destination "All Mountains", mountains_path, :mountain
      end
    end
  end

  def destination(label, path, symbol)
    link_to path do
      icon symbol
      plain label
      icon :arrow_up_right
    end
  end
end
