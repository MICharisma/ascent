class RollCallsController < ApplicationController
  before_action :authenticate_voter!
  before_action -> { authorize! :roll_call, to: :play? }
  include RollCall::Play
  helper_method :roll_call_intro, :roll_call_button

  private

  def learner = current_voter
  def catalog = RollCallCatalog
  def roll_call_button = "pill-button"
  def roll_call_intro = "Name candidates by their letters or match two clues from the public election record."
end
