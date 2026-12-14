# frozen_string_literal: true

# An immutable submission. Public associations are created only inside the
# independent MixingBoard decision, never while displaying or filing a draft.
class WireResearchProposal < ApplicationRecord
  belongs_to :voter
  attr_readonly :voter_id, :wire_id, :wire_grant_id, :wire_label, :request_id, :submission, :targets

  scope :owned_by, ->(actor) { where(voter: actor.account, wire_id: actor.wire_id) }

  def self.submit(actor, request_id:, **fields)
    submission = fields.deep_stringify_keys
    actor.account.with_lock do
      previous = owned_by(actor).find_by(request_id: request_id)
      if previous
        raise ArgumentError, "Choose a new request_id for changed research." unless previous.submission == submission
        next previous
      end

      research = AscentMcp::Research.new(submission)
      proposal = owned_by(actor).create!(wire_grant_id: actor.grant_id, wire_label: actor.wire_label,
        request_id: request_id, submission: submission, targets: research.targets)
      InEarMonitor::Outbox.record(actor.account, "wire_proposal_submitted", { wire_id: actor.wire_id, proposal_id: proposal.id })
      proposal
    end
  end

  def moderation_snapshot
    attributes.slice("id", "voter_id", "wire_id", "wire_grant_id", "wire_label", "submission", "targets")
  end

  def settle_review!(action)
    if action == "approve"
      research = AscentMcp::Research.new(submission, lock: true)
      raise MixingBoard::Conflict, "The catalog changed. Request a new proposal." unless research.targets == targets
      self.publication = research.publish!
    end
    InEarMonitor::Outbox.record(voter, "catalog_submission_reviewed",
      { wire_id: wire_id, proposal_id: id, status: action == "approve" ? "applied" : "rejected" })
  rescue ActiveRecord::RecordNotFound, ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid, ArgumentError
    raise MixingBoard::Conflict, "The candidacy, stance or source changed. Check the catalog before resubmitting."
  end

  def name
    "#{targets.fetch("name")} · #{targets["approach"] || submission.dig("source", "title")}"
  end

  def admin_display
    source = submission.fetch("source")
    evidence = submission.fetch("evidence", {})
    { type_label: "Campaign research", title: name,
      subtitle: [ targets["office"], targets["seat"], targets["election"], targets["election_date"] ].compact.join(" · "),
      content: evidence["quote"] || source["title"],
      fields: { "Wire" => wire_label, "Issue" => targets["issue"], "Approach" => targets["approach"],
        "Existing stance" => targets["explanation"], "Relation" => evidence["relation"]&.capitalize,
        "Wire interpretation" => evidence["interpretation"], "Offset in seconds" => evidence["offset_seconds"],
        "Title" => source["title"], "Kind" => source["kind"].humanize, "Published" => source["published_on"],
        "Source" => source["url"], "Archived copy" => source["archived_url"], "Summary" => source["summary"] } }
  end
end
