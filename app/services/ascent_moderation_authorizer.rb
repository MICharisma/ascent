# frozen_string_literal: true

class AscentModerationAuthorizer
  def self.can_review?(voter, _subject = nil)
    voter&.can_review?
  end

  def self.can_moderate?(voter, _subject = nil)
    voter&.can_moderate?
  end

  def self.can_resolve_escalation?(voter, _subject = nil)
    voter&.admin?
  end

  def self.owner_of(subject)
    subject.try(:owner) || subject.try(:created_by) || subject.try(:voter) || subject.try(:creator)
  end

  def self.trusted_creator?(voter, _subject = nil)
    voter&.admin?
  end

  def self.subject_label(subject)
    subject.try(:name) || subject.try(:title) || "#{subject.class.name}##{subject.id}"
  end
end
