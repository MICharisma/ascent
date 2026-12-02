class PublicMountainPolicy < ApplicationRecordPolicy
  def show?
    record.voter.publicly_visible_to?(voter) || moderator?
  end
end
