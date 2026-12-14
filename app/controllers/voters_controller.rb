class VotersController < ApplicationController
  before_action :set_voter, only: %i[ show edit update hide_profile destroy ]

  def index
    voters_scope = Voter.includes(:role_assignment).order(:last_name, :first_name, :id)
    @pagy, @voters = pagy(voters_scope)
    render Views::Voters::IndexView.new(voters: @voters, pagy: @pagy)
  end

  def show
    render Views::Voters::ShowView.new(voter: @voter)
  end

  def new
    @voter = Voter.new
    render Views::Voters::NewView.new(voter: @voter)
  end

  def edit
    render Views::Voters::EditView.new(voter: @voter)
  end

  def create
    @voter = Voter.new(voter_params)

    if @voter.save
      redirect_to @voter, notice: "Voter was successfully created."
    else
      render Views::Voters::NewView.new(voter: @voter), status: :unprocessable_entity
    end
  end

  def update
    if @voter.update(voter_params)
      redirect_to @voter, notice: "Voter was successfully updated.", status: :see_other
    else
      render Views::Voters::EditView.new(voter: @voter), status: :unprocessable_entity
    end
  end

  def hide_profile
    hidden = ActiveModel::Type::Boolean.new.cast(params.dig(:voter, :profile_hidden))
    @voter.update!(profile_hidden: hidden)
    notice = @voter.profile_hidden? ? "Voter profile is now hidden." : "Voter profile is now visible."
    redirect_to @voter, notice: notice, status: :see_other
  end

  def destroy
    @voter.destroy!
    redirect_to voters_url, notice: "Voter was successfully destroyed.", status: :see_other
  end

  private

  def set_voter
    @voter = Voter.with_voting_activity.find(params[:id])
  end

  def voter_params
    keys = [ :first_name, :last_name, :birth_date, :is_verified ]
    keys << :public_influencer if @voter == current_voter
    params.require(:voter).permit(*keys)
  end
end
