# frozen_string_literal: true

class Views::SiteGuide < Views::ApplicationView
  GUIDE = YAML.load_file(Rails.root.join("config/content/site_guide.yml")).deep_symbolize_keys.freeze

  def view_template
    article(class: "site-guide") do
      introduction GUIDE.fetch(:hero)
      h2(class: "guide-label") { "How a visit goes" }
      ol(class: "visit-list") do
        GUIDE.fetch(:beats).each_with_index do |beat, index|
          li do
            span(aria: { hidden: true }) { (index + 1).to_s.rjust(2, "0") }
            div do
              h3 { wording beat, :title }
              p { wording beat, :body }
            end
          end
        end
      end
      questions GUIDE.fetch(:faqs)
    end
  end

  private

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
