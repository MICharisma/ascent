# frozen_string_literal: true

class ModerationPolicy < ApplicationRecordPolicy
  def index?
    moderator?
  end

  def review?
    moderator?
  end

  def resolve_reports?
    moderator?
  end

  def escalate?
    moderator?
  end

  def resolve_escalation?
    admin?
  end

  def create_report?
    voter.present?
  end
end
