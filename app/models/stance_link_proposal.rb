# frozen_string_literal: true

# The admin form edits the entire set of source links. Keep the published set
# intact until review and refuse to overwrite a newer decision or attribution.
class StanceLinkProposal < ApplicationRecord
  belongs_to :voter
  attr_readonly :voter_id, :original, :proposed_links

  def self.valid_links?(links)
    return true if links.blank?

    addresses = links.split(/[,\s]+/)
    addresses.any? && addresses.all? { |url| Communication.valid_source_url?(url) }
  end

  def self.capture(stance)
    stance.attributes.slice("id", "candidacy_id", "approach_id", "explanation", "evidence_links")
      .merge("candidate" => stance.candidacy.name, "election" => stance.candidacy.election.name,
        "office" => stance.candidacy.office.name, "approach" => stance.approach.title)
  end

  def self.propose!(stance, voter, links)
    find_or_create_by!(voter: voter, original: capture(stance), proposed_links: links, moderation_status: "pending")
  end

  def name
    "#{original.fetch("candidate")} · #{original.fetch("approach")}"
  end

  def admin_display
    fields = { "Stance" => original["explanation"], "Current links" => original["evidence_links"].presence || "None" }
    proposed_links.split(/[,\s]+/).each_with_index { |url, i| fields["Proposed link #{i + 1}"] = url }
    { type_label: "Stance evidence", title: name, subtitle: [ original["office"], original["election"] ].join(" · "),
      content: proposed_links.present? ? "Review the proposed evidence links." : "Remove all evidence links.",
      fields: fields }
  end

  def moderation_snapshot
    attributes.slice("id", "voter_id", "original", "proposed_links")
  end

  def settle_review!(action)
    return unless action == "approve"

    stance = Stance.lock.find_by(id: original.fetch("id"))
    unless stance && self.class.capture(stance) == original
      raise MixingBoard::Conflict, "The stance or its sources have changed. Request a fresh set of links."
    end
    stance.update!(evidence_links: proposed_links.presence)
  end
end
