module ModeratedVoterContent
  extend ActiveSupport::Concern

  included do
    scope :visible, -> { active.where(moderation_status: "approved") }
    before_create :submit_profile_content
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

  def submit_profile_content
    return if hidden_by_moderators? || voter.admin?

    self.moderation_status = "pending"
    moderation_status_will_change!
  end

  def advance_moderation_revision
    self.moderation_revision += 1
    submit_profile_content
  end
end
