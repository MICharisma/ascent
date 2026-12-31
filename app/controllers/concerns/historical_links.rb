# frozen_string_literal: true

module HistoricalLinks
  extend ActiveSupport::Concern

  # Citizens and candidacies resolve their IDs before checking merge redirects.
  PAGE_TABLES = %w[
    approaches area_of_concerns counties countries districts elections endorsements governance_types
    governing_bodies issues municipalities offices official_codes organizations policies
    positions races stances states topics years
  ].index_by(&:itself).merge("parties" => "organizations", "candidacy_cards" => "candidacies").freeze
  FILTERS = {
    "approaches" => %i[topic_id issue_id],
    "candidacies" => %i[citizen_id race_id],
    "citizens" => %i[state_id],
    "counties" => %i[state_id],
    "districts" => %i[state_id],
    "endorsements" => %i[state_id county_id organization_id],
    "governing_bodies" => %i[governance_type_id],
    "issues" => %i[topic_id],
    "maps" => %i[state_id],
    "municipalities" => %i[state_id county_id],
    "offices" => %i[state_id governing_body_id],
    "official_codes" => %i[policy_id],
    "organizations" => %i[state_id],
    "parties" => %i[state_id],
    "policies" => %i[governing_body_id],
    "race_results" => %i[race_id],
    "races" => %i[state_id office_id election_id],
    "states" => %i[country_id]
  }.freeze

  included do
    before_action :resolve_historical_links, if: -> { request.get? || request.head? }
  end

  private

  def resolve_historical_links
    table = PAGE_TABLES[controller_path]
    if table && request.path_parameters.key?(:id)
      params[:id] = HistoricalRecordId.resolve(table, params[:id])
    end

    if controller_path == "candidacies" && params[:person_id].present?
      params[:citizen_id] ||= params[:person_id]
    end
    FILTERS.fetch(controller_path, []).each do |key|
      next unless params[key].present?

      table = key.to_s.delete_suffix("_id").pluralize
      params[key] = HistoricalRecordId.resolve(table, params[key])
    end
  end
end
