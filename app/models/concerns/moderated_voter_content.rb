# Profile statements and links go live when saved. A moderator can hide one after a report, and the
# voter's own active switch never brings it back.
module ModeratedVoterContent
  extend ActiveSupport::Concern

  included do
    scope :visible, -> { active.where(moderation_status: "approved") }
    before_update :advance_moderation_revision, if: :moderated_content_changed?
  end

  def hidden_by_moderators?
    moderation_status == "hidden"
  end

  def moderation_snapshot
    attributes.slice(*moderated_fields).merge("type" => self.class.name, "id" => id)
  end

  private

  def moderated_fields
    MixingBoard.configuration.subject_for(self.class).content_fields.map(&:to_s)
  end

  def moderated_content_changed?
    changes.keys.intersect?(moderated_fields)
  end

  def advance_moderation_revision
    self.moderation_revision += 1
  end
end
