class MunicipalitiesController < ApplicationController
  before_action :set_municipality, only: %i[ show edit update destroy ]

  def index
    municipalities_scope = Municipality.order(:name, :id)
    municipalities_scope = municipalities_scope.named_like(filters["q"]) if filters["q"].present?
    municipalities_scope = municipalities_scope.in_state(State.find(filters["state_id"])) if filters["state_id"].present?
    municipalities_scope = municipalities_scope.where(county_id: filters["county_id"]) if filters["county_id"].present?
    if turbo_frame_request_id == "town-matches"
      towns = municipalities_scope.includes(:county).limit(5).to_a
      return render Views::Municipalities::TownMatches.new(towns: towns, query: filters["q"].to_s)
    end

    counties = County.includes(:state).order(:name, :id)
    counties = counties.where(state_id: filters["state_id"]) if filters["state_id"].present?
    @pagy, @municipalities = pagy(municipalities_scope.includes(:county, state: :country))
    render Views::Municipalities::IndexView.new(municipalities: @municipalities, pagy: @pagy, filters: filters, states: State.order(:name),
      counties: counties,
      county: (County.includes(:state).find(filters["county_id"]) if filters["county_id"].present?))
  end

  def show
    render Views::Municipalities::ShowView.new(municipality: @municipality)
  end

  def new
    @municipality = Municipality.new
    render Views::Municipalities::NewView.new(municipality: @municipality)
  end

  def edit
    render Views::Municipalities::EditView.new(municipality: @municipality)
  end

  def create
    @municipality = Municipality.new(municipality_params)
    @municipality.build_jurisdiction(parent: (@municipality.county || @municipality.state)&.jurisdiction)

    if @municipality.save
      redirect_to @municipality, notice: "Municipality was successfully created."
    else
      render Views::Municipalities::NewView.new(municipality: @municipality), status: :unprocessable_entity
    end
  end

  def update
    if @municipality.update(municipality_params)
      redirect_to @municipality, notice: "Municipality was successfully updated.", status: :see_other
    else
      render Views::Municipalities::EditView.new(municipality: @municipality), status: :unprocessable_entity
    end
  end

  def destroy
    @municipality.destroy!
    redirect_to municipalities_url, notice: "Municipality was successfully destroyed.", status: :see_other
  end

  private

  def filters
    @filters ||= params.permit(:q, :state_id, :county_id).to_h.tap do |values|
      if values["state_id"].present? && values["county_id"].present?
        values.delete("county_id") unless County.where(state_id: values["state_id"]).exists?(id: values["county_id"])
      end
    end
  end

  def set_municipality
    @municipality = Municipality.find(params[:id])
  end

  def municipality_params
    params.require(:municipality).permit(:name, :state_id, :county_id)
  end
end
