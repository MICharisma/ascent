# frozen_string_literal: true

class Views::Pages::HomeView < Views::Pages::StoryPage
  include Phlex::Rails::Helpers::ImageTag

  prop :active_races, ActiveRecord::Relation
  prop :metrics, Hash

  def view_template
    story "home-page" do
      introduction @page.fetch(:hero)
      directory
      voting @page.fetch(:pillars)
      active_races @page.fetch(:active_races)
      supporters @page.fetch(:supporters)
    end
  end

  private

  def introduction(hero)
    header(class: "ascent-landscape") do
      image_tag "ascent-summit.webp", alt: "", width: 1859, height: 846, fetchpriority: "high", class: "ascent-summit"
      div(class: "ascent-width") do
        div(class: "ascent-heading") do
          p(class: "ascent-kicker") { hero.fetch(:kicker) }
          h1 do
            plain hero.fetch(:title)
            whitespace
            em { hero.fetch(:emphasis) }
          end
          p(class: "ascent-intro") { hero.fetch(:lead) }
          div(class: "ascent-actions") do
            link_to mountains_path, class: "ascent-demo" do
              icon :mountain
              plain hero.fetch(:mountains_link)
            end
            link_to approval_voting_path, class: "ascent-link" do
              plain hero.fetch(:approval_voting_link)
              icon :arrow_up_right
            end
          end
        end
        div(class: "ascent-flight", aria: { hidden: true }, data: { butterfly_target: "perch" }) do
          svg(viewbox: "0 0 150 100", class: "ascent-trail") do |s|
            s.path(d: "M3 91C40 91 93 58 71 42C46 24 26 91 86 64Q112 53 131 18")
          end
          Butterfly()
        end
      end
    end
  end

  def directory
    nav(class: "ascent-directory", aria: { label: @page.fetch(:directory) }) do
      div(class: "ascent-width") do
        metric :elections, Election, elections_path
        metric :offices, Office, offices_path
        metric :topics, Topic, topics_path
        metric :issues, Issue, issues_path
      end
    end
  end

  def metric(key, model, path)
    link_to path do
      entity_icon model
      strong { delimited @metrics.fetch(key) }
      span { @page.fetch(:metrics).fetch(key) }
    end
  end

  def voting(content)
    section(class: "ascent-voting ascent-width") do
      p(class: "ascent-kicker") { content.fetch(:kicker) }
      h2 { content.fetch(:title) }
      div(class: "ascent-pillars") do
        content.fetch(:items).each do |item|
          article do
            icon item.fetch(:icon)
            h3 { item.fetch(:title) }
            p { item.fetch(:copy) }
          end
        end
      end
    end
  end

  def active_races(content)
    section(class: "ascent-races ascent-width") do
      div do
        p(class: "ascent-kicker") { content.fetch(:kicker) }
        h2 { @active_races.any? ? content.fetch(:title) : content.fetch(:empty).fetch(:title) }
      end
      StoryRaces(races: @active_races, content: content)
    end
  end

  def supporters(content)
    aside(class: "ascent-support") do
      div(class: "ascent-width") do
        p { content.fetch(:copy) }
        link_to supporters_path, class: "ascent-link" do
          plain content.fetch(:link)
          icon :arrow_up_right
        end
      end
    end
  end
end
