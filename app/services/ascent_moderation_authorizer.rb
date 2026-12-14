# frozen_string_literal: true

class AscentModerationAuthorizer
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
