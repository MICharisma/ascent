# frozen_string_literal: true

module AscentMcp
  # Only public campaign records are exposed. Personal filters, ratings and ballots
  # have no part in a Wire's research context.
  module Catalog
    extend self

    def campaigns
      Candidacy.where(citizen_id: Citizen.real.select(:id), race_id: Race.joins(:election).where(elections: { is_mock: false }).select(:id))
    end

    def find_candidacies(query:, place: nil, offset: 0)
      rows = campaigns.where(citizen_id: Citizen.named_like(query).select(:id))
      rows = rows.where(race_id: Race.in_place_named(place).select(:id)) if place.present?
      page(rows.includes(:citizen).with_election_context.order(:id), offset) { |row| candidacy(row) }
    end

    def candidacy(row)
      office = row.race.office
      election = row.race.election
      { candidacy_id: row.id, name: row.citizen.display_name, office: office.name, seat: office.seat_label,
        jurisdiction: office.jurisdiction.name, election: election.name, election_kind: election.kind,
        election_date: election.election_date.iso8601, status: row.status }.compact
    end

    def find_approaches(query:, offset: 0)
      matching_policies = Policy.titled_like(query)
      rows = Approach.titled_like(query)
        .or(Approach.where(issue_id: Issue.titled_like(query).select(:id)))
        .or(Approach.where(issue_id: Issue.where(topic_id: Topic.titled_like(query).select(:id)).select(:id)))
        .or(Approach.where(id: matching_policies.select(:approach_id)))
      page_of_records(rows.includes(issue: :topic).order(:title, :id), offset) do |approaches|
        policies = policies_by_approach(approaches, query)
        approaches.map do |row|
          matches = policies.fetch(row.id, [])
          approach(row).merge(description: row.description, policies: matches.map { |p| { id: p.id, title: p.title, status: p.status } })
        end
      end
    end

    # Keep the ten-policy limit per approach, with direct title matches first.
    def policies_by_approach(approaches, query)
      pattern = "%#{Policy.sanitize_sql_like(query.strip)}%"
      rank = Arel.sql("ROW_NUMBER() OVER (PARTITION BY approach_id ORDER BY title ILIKE ? DESC, title, id) AS policy_rank", pattern)
      ranked = Policy.where(approach: approaches).select(:id, :approach_id, :title, :status, rank)
      Policy.from(ranked, :policies).where("policy_rank <= 10").order(:approach_id, :policy_rank).group_by(&:approach_id)
    end

    def approach(row)
      { approach_id: row.id, approach: row.title, issue: row.issue.title, topic: row.issue.topic.title }
    end

    def inspect_research(candidacy_id:, approach_id: nil, offset: 0)
      candidate = campaigns.find(candidacy_id)
      context = { candidacy: candidacy(candidate) }
      if approach_id
        selected = Approach.find(approach_id)
        stance = candidate.stances.find_by(approach: selected)
        context.merge!(approach: approach(selected), stance: stance && { id: stance.id, explanation: stance.explanation, links: stance.source_links })
        rows = StanceEvidence.where(stance: stance).joins(:communication).includes(:communication)
          .order("communications.published_on ASC", :id)
        context.merge(page(rows, offset) do |item|
          item.slice(:relation, :quote, :offset_seconds, :interpretation).merge(source: source(item.communication))
        end)
      else
        stances = candidate.stances.includes(:stance_evidences, approach: { issue: :topic }).order(:id)
        summaries = page(stances, offset) do |stance|
          approach(stance.approach).merge(stance_id: stance.id, explanation: stance.explanation,
            sources: stance.source_count, contradictions: stance.stance_evidences.count { |item| item.relation == "contradicts" })
        end
        recent = Communication.for_profile(candidate.citizen, [ candidate ]).order(published_on: :desc, id: :desc).limit(10)
        context.merge(summaries, recent_sources: recent.map { |item| source(item) })
      end
    end

    def source(item)
      item.slice(:id, :kind, :title, :published_on, :url, :archived_url, :availability, :summary)
    end

    def page(scope, offset, &render)
      page_of_records(scope, offset) { |records| records.map(&render) }
    end

    def page_of_records(scope, offset)
      rows = scope.offset(offset).limit(11).to_a
      { results: yield(rows.first(10)), next_offset: (offset + 10 if rows.size > 10) }.compact
    end
  end
end
