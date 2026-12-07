# frozen_string_literal: true

# Where a record a voter can save or follow lives. Most have their own page; an influencer's page goes by
# invite token, a slate lives in the tier_lists engine, and a communication has only its original.
module Views::EngageableLinks
  private

  def engageable_path(record)
    case record
    when Voter then influencer_path(token: record.invite_token)
    when TierLists::List then view_context.tier_lists.list_path(record)
    when Communication then record.url
    else polymorphic_path(record)
    end
  end

  def engageable_url(record)
    case record
    when Voter then influencer_url(token: record.invite_token)
    when TierLists::List then view_context.tier_lists.list_url(record)
    when Communication then record.url
    else polymorphic_url(record)
    end
  end
end
