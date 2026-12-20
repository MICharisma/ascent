# frozen_string_literal: true

# Filters, tabs and rows share a URL-backed frame, keeping the page heading in place.
#   IndexPage(title: "Every race", records: @races, pagy: @pagy, noun: "race", frame: "races-list",
#     tabs: method(:status_tabs), filters: method(:filter_form), clear_path: races_path) { |race| ListRow(...) }
class Views::Components::IndexPage < Views::ApplicationView
  prop :title, String
  prop :records, ActiveRecord::Relation
  prop :pagy, _Nilable(Pagy)
  prop :noun, String
  prop :frame, String
  prop :eyebrow, _Nilable(String)
  prop :lede, _Nilable(String)
  prop :trail, Array, default: -> { [] }
  prop :clear_path, _Nilable(String)
  prop :empty_title, _Nilable(String)
  prop :empty_text, _Nilable(String)
  prop :actions, _Callable?
  prop :tabs, _Callable?
  prop :filters, _Callable?
  prop :aside, _Callable?

  def view_template(&row)
    div(class: "index-page #{@frame}-page") do
      ResultsFrame(frame: @frame, count: @pagy&.count || @records.size, title: @title, heading: method(:heading), aside: @aside) do
        FlashMessages() if view_context.turbo_frame_request?
        @tabs&.call
        div(class: "index-filters") { @filters.call } if @filters
        @records.any? ? results(&row) : empty_state
      end
    end
  end

  private

  def heading
    PageHeader(title: @title, trail: @trail, eyebrow: @eyebrow, lede: @lede, icon_for: @records.model,
      modifier: "index-header", &(proc { @actions.call } if @actions))
  end

  def results(&row)
    p(class: "index-count", role: "status") { "#{delimited(@pagy&.count || @records.size)} #{@noun.pluralize(@pagy&.count || @records.size)}" }
    ul(class: "list-rows", data: { controller: "reveal" }) { with_engagements { @records.each(&row) } }
    Pagination(pagy: @pagy, noun: @noun.pluralize, frame: @frame)
  end

  # Rows of records visitors can save or follow show the compact engagement button; one summary loads
  # the marks and counts for the whole page.
  def with_engagements
    return yield unless @records.model.include?(Engagements::Engageable)

    context[:engagements] = Engagements::Summary.new(@records.to_a, current_voter)
    yield
  ensure
    context.delete(:engagements)
  end

  def empty_state
    section(class: "index-empty") do
      span(class: "index-empty-icon") { icon(:search_x) }
      h2(class: "card-title") { @empty_title || "No #{@noun.pluralize} match" }
      p(class: "card-text") { @empty_text || "Try a different search or fewer filters." }
      PillLink(label: "Clear filters", path: @clear_path, variant: "outline") if @clear_path
    end
  end
end
