# frozen_string_literal: true

class ModerationPolicy < ApplicationRecordPolicy
  def index?
    table_moderate? || moderator?
  end

  def review?
    table_moderate? || moderator?
  end

  def resolve_reports?
    table_moderate? || moderator?
  end

  def escalate?
    table_moderate? || moderator?
  end

  def resolve_escalation?
    table_resolve_escalation? || admin?
  end

  def create_report?
    voter.present?
  end

  private

  def table_moderate?
    !!MixingBoard.configuration.authorize_adapter&.can_moderate?(voter, nil)
  end

  def table_resolve_escalation?
    !!MixingBoard.configuration.authorize_adapter&.can_resolve_escalation?(voter, nil)
  end
end
