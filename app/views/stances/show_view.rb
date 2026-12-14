# frozen_string_literal: true

# A candidate’s reported stance on one approach, with dated sources and
# the path back to the issue it addresses. The side column places the candidacy and their other stances.
class Views::Stances::ShowView < Views::ApplicationView
  prop :stance, Stance

  def view_template
    div(class: "record-page policy-page", id: dom_id(@stance, :show)) do
      PageHeader(title: "#{citizen.display_name} on #{@stance.approach.title}", trail: trail_for(@stance), current: citizen.display_name,
        eyebrow: eyebrow, lede: summary, record: @stance) do
        PillLink(label: "Their candidacy", path: candidacy_path(candidacy), icon: :badge_check, variant: "outline")
      end
      PolicyPath(approach: @stance.approach, current: :position)
      div(class: "place-layout") do
        div(class: "place-main") do
          approach_section
          evidence_section
        end
        aside(class: "place-aside", aria: { label: "About this candidate" }) do
          candidacy_card
          other_stances
          admin_card
        end
      end
    end
  end

  private

  def candidacy
    @stance.candidacy
  end

  def citizen
    candidacy.citizen
  end

  def summary
    return "Sources conflict with this recorded stance. Compare the dated evidence below." if @stance.conflicting_evidence?

    @stance.explanation.presence
  end

  def eyebrow
    [ "Stance", ("#{@stance.priority_level.capitalize} priority" if @stance.priority_level.present?) ].compact.join(" · ")
  end

  def approach_section
    approach = @stance.approach
    section(class: "place-section") do
      section_heading("The approach")
      h3(class: "issue-card-title") { link_to approach.title, approach, class: "place-race-link" }
      p(class: "card-text") { approach.description } if approach.description.present?
      link_to approach_path(approach, anchor: "approach-stances"), class: "text-link" do
        plain "Everyone who takes it"
        icon(:chevron_right)
      end
    end
  end

  def evidence
    @evidence ||= @stance.stance_evidences.includes(:communication).sort_by { |item| [ item.communication.published_on, item.id ] }
  end

  def evidence_section
    section(class: "place-section", id: "stance-evidence") do
      links = @stance.source_links
      section_heading("Evidence", (pluralize(evidence.size + links.size, "source") if evidence.any? || links.any?))
      if @stance.conflicting_evidence? && @stance.explanation.present? && evidence.none? { |item| item.interpretation == @stance.explanation }
        p(class: "card-text") do
          strong { "Recorded position" }
          plain " · #{@stance.explanation}"
        end
      end
      if evidence.empty? && links.empty?
        p(class: "card-text") { "No evidence is recorded for this stance yet." }
      else
        ul(class: "communication-list") do
          evidence.each { evidence_item(it) }
          links.each { legacy_item(it) }
        end
      end
    end
  end

  def evidence_item(item)
    communication = item.communication
    li(class: "communication-item") do
      a(href: communication.url, class: "text-link communication-link", target: "_blank", rel: "noopener") do
        plain communication.name
        icon(:external_link)
      end
      if communication.archived_url.present?
        a(href: communication.archived_url, class: "text-link", target: "_blank", rel: "noopener noreferrer") { "Archived copy" }
      end
      blockquote(class: "evidence-quote") { item.quote } if item.quote.present?
      if item.interpretation.present?
        p(class: "card-text") do
          strong { "Reviewed interpretation" }
          plain " · #{item.interpretation}"
        end
      end
      span(class: "communication-meta") do
        [ item.relation.capitalize, communication.kind.humanize, communication.published_on.strftime("%b %-d, %Y"), (item.timestamp && "at #{item.timestamp}") ]
          .compact.join(" · ")
      end
    end
  end

  def legacy_item(url)
    li(class: "communication-item") do
      a(href: url, class: "text-link communication-link", target: "_blank", rel: "noopener") do
        plain URI(url).host.to_s.delete_prefix("www.")
        icon(:external_link)
      end
      span(class: "communication-meta") { url }
    end
  end

  def candidacy_card
    race = candidacy.race
    SideCard(heading: "The candidacy") do
      dl(class: "place-facts-list") do
        FactRow(label: "Candidate") { link_to citizen.display_name, citizen, class: "text-link" }
        FactRow(label: "Running for") { link_to race.office.name, race, class: "text-link" }
        FactRow(label: "Election") { link_to race.election.name, race.election, class: "text-link" }
      end
    end
  end

  def other_stances
    others = candidacy.stances.where.not(id: @stance.id).includes(:approach).to_a
    return if others.empty?

    SideCard(heading: "Their other stances") do
      ul(class: "nearby-list") { others.each { |other| li { link_to other.approach.title, other, class: "text-link" } } }
    end
  end

  def admin_card
    return unless current_voter&.admin?

    SideCard(heading: "Admin", modifier: "admin-card") { Ui::ResourceActions(resource: @stance) }
  end
end
