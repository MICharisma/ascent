class RollCallPolicy < ApplicationPolicy
  def play?
    voter.present?
  end
end
