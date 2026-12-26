# frozen_string_literal: true

class Views::SiteGuide < Views::ApplicationView
  GUIDE = YAML.load_file(Rails.root.join("config/content/site_guide.yml")).deep_symbolize_keys.freeze

  def view_template
    article(class: "site-guide", data: { controller: "guide", layout: "centered", action: "turbo:before-cache@document->guide#reset" }) do
      label(class: "layout-picker", hidden: true, data: { guide_target: "picker" }) do
        plain "Layout"
        select(data: { guide_target: "mode", action: "guide#switch" }) do
          option(value: "centered") { "Centered scroll" }
          option(value: "spatial") { "Left/right rectangles" }
          option(value: "onboarding") { "Onboarding fades" }
          option(value: "random") { "Random fades" }
        end
      end
      introduction GUIDE.fetch(:hero)
      h2(class: "guide-label") { "How a visit goes" }
      controls
      ol(class: "visit-list") do
        GUIDE.fetch(:beats).each_slice(2).with_index do |pair, index|
          pair.each { |beat| feature beat }
          GUIDE.fetch(:faqs).slice(index * 2, 2).each do |faq|
            li(class: "quick-answer", data: { guide_target: "card" }) do
              p(class: "guide-label") { "Quick Q&A · #{faq.fetch(:category)}" }
              h3 { wording faq, :question }
              p { wording faq, :answer }
            end
          end
        end
      end
      questions GUIDE.fetch(:faqs)
    end
  end

  private

  def controls
    div(class: "tour-controls", hidden: true, data: { guide_target: "controls" }) do
      div(class: "step-rail") do
        6.times do |i|
          button(type: "button", data: { guide_target: "step", action: "guide#jump" }) { "0#{i + 1}" }
        end
      end
      progress(max: 6, value: 1, aria: { label: "Tour progress" }, data: { guide_target: "progress" })
      div(class: "tour-actions") do
        button(type: "button", class: "ordered", data: { action: "guide#previous" }) { "Prev" }
        button(type: "button", data: { guide_target: "play", action: "guide#toggle" }) { "Pause" }
        button(type: "button", data: { guide_target: "next", action: "guide#next" }) { "Next" }
        button(type: "button", class: "ordered", data: { guide_target: "pace", action: "guide#pace" }) { "5s pace" }
        button(type: "button", class: "shuffled", data: { action: "guide#shuffle" }) { "Reshuffle" }
      end
      label do
        input(type: "checkbox", data: { guide_target: "still", action: "guide#changeMotion" })
        span(data: { guide_target: "label" })
      end
      div(class: "discovery shuffled") do
        span(data: { guide_target: "count" })
        12.times { span(data: { guide_target: "pip" }) }
      end
    end
  end

  def feature(beat)
    number = beat.fetch(:onboarding_step)
    faq = GUIDE.fetch(:faqs).find { |item| item[:onboarding_step] == number } || GUIDE.fetch(:faqs)[number - 1]
    li(class: "feature", data: { guide_target: "card feature" }) do
      span(class: "step-number", aria: { hidden: true }) { "0#{number}" }
      div(class: "feature-copy") do
        p(class: "guide-label") { "#{beat.fetch(:kicker)} · #{beat.fetch(:category)}" }
        h3 { wording beat, :title }
        p { wording beat, :body }
        p(class: "suggestion") { beat.fetch(:try_it) }
      end
      div(class: "example") do
        example beat.dig(:artifact, :kind), beat.dig(:artifact, :data)
      end
      div(class: "paired") do
        strong { wording faq, :question }
        p { wording faq, :answer }
      end
    end
  end

  def row(label, value)
    div(class: "sample-row") do
      strong { label }
      span { value }
    end
  end

  def example(kind, data)
    case kind
    when "mountain_slider"
      div(class: "peaks") do
        data.fetch(:candidates).each do |candidate|
          score = candidate.fetch(:score)
          div(data: { score: score }, class: ("approved" if score >= data[:baseline]), style: "--height: #{score / 5.0}%") do
            span { score.to_s }
            strong { candidate[:name] }
          end
        end
      end
      label do
        span(role: "status") { "Baseline #{data[:baseline]} · 3 of 5 approved" }
        input(type: "range", min: 50, max: 470, step: 10, value: data[:baseline], data: { action: "input->guide#adjust" })
      end
    when "pillar_trio"
      data[:items].each { |item| row item[:name], item[:note] }
    when "palette_strip"
      data[:swatches].each do |swatch|
        div(style: "border-left: 1rem solid #{swatch[:hex]}; padding-left: 0.5rem") { row swatch[:name], swatch[:role] }
      end
    when "civic_chain"
      data[:links].each { |link| row link[:kind], link[:example] }
    when "ballot_layers"
      data[:levels].each { |level| row level[:level], level[:code] }
    when "seed_snippet"
      strong { data[:filename] }
      data[:lines].each { |line| p { code { line } } }
    end
  end

  def introduction(hero)
    p(class: "guide-label") { hero.fetch(:kicker) }
    h1 { wording hero, :headline }
    p { wording hero, :lead }
    div(class: "guide-actions") do
      a(href: mountains_path) { GUIDE.dig(:site, :cta_primary) }
      a(href: approval_voting_path) { GUIDE.dig(:site, :cta_secondary) }
      a(href: "#questions") { "FAQ" }
    end
    div(class: "access-grid") do
      %w[guest member].each do |role|
        section do
          h2(class: "guide-label") { hero.fetch(:access).fetch(:"#{role}_label") }
          p { hero.fetch(:access).fetch(:"#{role}_summary") }
        end
      end
    end
  end

  def questions(items)
    section(id: "questions", data: { controller: "faq" }) do
      h2 { "Frequently asked questions" }
      div(class: "question-tools", hidden: true, data: { faq_target: "tools" }) do
        input(type: "search", placeholder: "Search questions and answers", aria: { label: "Search questions and answers" },
          data: { faq_target: "search", action: "input->faq#filter" })
        (["All"] + items.pluck(:category).uniq).each do |category|
          button(type: "button", aria: { pressed: (category == "All").to_s },
            data: { faq_target: "category", action: "faq#choose" }) { category }
        end
        button(type: "button", data: { faq_target: "expand", action: "faq#expand" }) { "Open all" }
      end
      p(hidden: true, role: "status", data: { faq_target: "empty" }) { "No matches. Try another category or search term." }
      items.each_with_index do |item, index|
        details(open: index < 2, data: { category: item.fetch(:category), faq_target: "item", action: "toggle->faq#update" }) do
          summary { wording item, :question }
          p { wording item, :answer }
        end
      end
    end
  end

  def wording(item, field)
    @seed ||= view_context.request.session.fetch(:guide_seed) { |key| view_context.request.session[key] = SecureRandom.hex(8) }
    collection = item.key?(:question) ? "faqs" : "beats"
    section = item[:key] ? "#{collection}.#{item.fetch(:key)}" : "hero"
    key = "#{GUIDE.dig(:site, :id)}.#{section}.#{field}"
    variant = Digest::SHA256.hexdigest("#{@seed}:#{key}").to_i(16).even? ? :a : :b
    item.fetch(field).fetch(:variants).fetch(variant)
  end
end
