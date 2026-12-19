# frozen_string_literal: true

require "rails_helper"

RSpec.describe "MixingBoard moderation integration", type: :request do
  let(:author) { create(:voter) }
  let(:reporter) { create(:voter) }
  let(:moderator) { create(:voter, role: "moderator") }
  let(:admin) { create(:voter, role: "admin") }
  let(:citizen) { create(:citizen, first_name: "Elena", last_name: "Rivera", fictional: false) }

  def create_pending_shout_out(creator:, message: "Community shout-out!")
    sign_in creator
    post shout_out_drafts_path, params: {
      shout_out_draft: {
        target_keys: [ "Citizen:#{citizen.id}" ],
        message: message,
        blast: "plain",
        boom: "still"
      }
    }
    draft = ShoutOutDraft.last
    post shout_outs_path, params: { draft_id: draft.id, draft_revision: draft.lock_version }
    sign_out creator
    ShoutOut.last
  end

  it "runs ShoutOut review queue, report filing, report resolution, and signal emission end-to-end" do
    shout_out = create_pending_shout_out(creator: author)
    expect(shout_out.moderation_status).to eq("pending")
    expect(shout_out.moderation_decisions.last.disposition).to eq("submitted")

    # Non-moderators cannot access queue or approve
    sign_in reporter
    get moderation_queue_path
    expect(response).to redirect_to(root_path)
    patch moderation_review_path(subject_type: "ShoutOut", id: shout_out.id),
      params: { review_action: "approve", revision: 1, status: "pending" }, as: :json
    expect(response).to redirect_to(root_path)
    sign_out reporter

    # Moderator sees pending shout-out in queue and approves it
    sign_in moderator
    get moderation_queue_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Community shout-out!")

    # Stale revision returns 409 Conflict
    patch moderation_review_path(subject_type: "ShoutOut", id: shout_out.id),
      params: { review_action: "approve", revision: 99, status: "pending" }, as: :json
    expect(response).to have_http_status(:conflict)

    patch moderation_review_path(subject_type: "ShoutOut", id: shout_out.id),
      params: { review_action: "approve", revision: 1, status: "pending" }, as: :json
    expect(response).to have_http_status(:ok)
    expect(shout_out.reload.moderation_status).to eq("approved")
    sign_out moderator

    # Live shout-out appears on /feed and accepts reports into MixingBoard::Report
    get feed_path
    expect(response.body).to include("Community shout-out!")

    sign_in reporter
    post shout_out_shout_out_reports_path(shout_out),
      params: { shout_out_report: { reason: "Spam", note: "Repeated link" } }
    expect(response).to redirect_to(feed_path)
    report = shout_out.moderation_reports.open.sole
    sign_out reporter

    # Moderator sees report queue and hides the shout-out
    sign_in moderator
    get moderation_reports_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("1 open report (")

    patch moderation_report_resolution_path(subject_type: "ShoutOut", id: shout_out.id),
      params: {
        report_action: "hide",
        revision: 1,
        last_report_id: report.id,
        disposition: "hide_policy",
        internal_reason: "Confirmed spam"
      }, as: :json
    expect(response).to have_http_status(:ok)
    expect(shout_out.reload.moderation_status).to eq("hidden")
    expect(report.reload.resolution).to eq("hidden")
    expect(shout_out.moderation_signals.pluck(:role).sort).to include("author", "reporter", "reviewer")
  end

  it "enforces escalation and admin-only resolution" do
    shout_out = create_pending_shout_out(creator: author, message: "Escalated shout-out")

    sign_in moderator
    post moderation_escalate_path(subject_type: "ShoutOut", id: shout_out.id),
      params: { reason: "Needs admin call", revision: 1, status: "pending", request_key: "asc-esc-1" }, as: :json
    expect(response).to have_http_status(:created)
    escalation = MixingBoard::Escalation.open.find_by!(subject: shout_out)
    sign_out moderator

    sign_in admin
    get moderation_escalations_path
    expect(response).to have_http_status(:ok)
    forms = response.parsed_body.css("form[action='#{moderation_escalation_path(escalation)}']")
    expect(forms.map { it.at_css("input[name='resolution']")["value"] }).to eq(%w[approve no_change])
    expect(forms.map { it.at_css("input[name='lock_version']")["value"] }).to all(eq(escalation.lock_version.to_s))
    expect(response.parsed_body.text).to include("Needs admin call")

    patch moderation_escalation_path(escalation),
      params: { resolution: "approve", lock_version: escalation.lock_version, internal_reason: "Safe to publish" }, as: :json
    expect(response).to have_http_status(:ok)
    expect(shout_out.reload.moderation_status).to eq("approved")
    expect(escalation.reload.resolution).to eq("approve")
  end

  it "audits Channel approvals and rejections in MixingBoard" do
    channel = Channel.create!(platform: "youtube", handle: "@elena_rivera", review_status: "pending")
    channel.approve!(moderator)

    decision = MixingBoard::Decision.find_by!(subject: channel, action: "approve")
    expect(decision.to_status).to eq("approved")
    expect(MixingBoard::Signal.where(subject: channel, actor: moderator, role: "reviewer")).to exist
  end

  it "respects voter.profile_hidden on PublicMountain and allows reporting registered subjects" do
    race = create(:race, :active)
    candidacy = create(:candidacy, race: race, status: "active", citizen: citizen)
    mountain = Mountain.new(voter: author, race: race)
    mountain.publish!(ratings: { candidacy.id => 360 }, baseline: 280)
    publication = mountain.share!

    author.update!(profile_hidden: true)

    get public_mountain_path(publication)
    expect(response).to redirect_to(new_voter_session_path)

    sign_in reporter
    get public_mountain_path(publication)
    expect(response).to redirect_to(root_path)

    post moderation_reports_path,
      params: { subject_type: "PublicMountain", subject_id: publication.id, reason: "Other", note: "Misleading title" },
      as: :json
    expect(response).to have_http_status(:created)
    expect(MixingBoard::Report.open.where(subject: publication, reporter: reporter)).to exist
    sign_out reporter

    sign_in moderator
    get public_mountain_path(publication)
    expect(response).to have_http_status(:ok)
  end

  it "renders shared MixingBoard queue/detail views, Turbo Stream quick Approve, return_to: next, Escalate, and TableAuthorizer grants" do
    first_so = create_pending_shout_out(creator: author, message: "First Ascent shout-out")
    second_so = create_pending_shout_out(creator: author, message: "Second Ascent shout-out")
    channel = Channel.create!(platform: "youtube", handle: "@elena_rivera", url: "https://youtube.com/@elena_rivera", review_status: "pending")

    table_mod = create(:voter)
    MixingBoard::GrantAuthorization.call(
      actor: table_mod,
      capabilities: %w[review moderate],
      reason: "Community steward",
      bootstrap: true
    )

    sign_in table_mod
    get moderation_queue_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("mb-type-badge", "mb-card-link", "mb-content-lead", "Shout-Out", "Channel")
    expect(response.body).to include("First Ascent shout-out", "Second Ascent shout-out", "@elena_rivera")

    # Quick Approve removes card via Turbo Stream
    patch moderation_review_path(subject_type: "ShoutOut", id: first_so.id),
      params: { decision: "approve", revision: 1, status: "pending", return_to: "queue" },
      headers: { "Accept" => "text/vnd.turbo-stream.html" }
    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("text/vnd.turbo-stream.html")
    expect(response.body).to include(%(target="mixing_board_row_shoutout_#{first_so.id}"))
    expect(first_so.reload.moderation_status).to eq("approved")

    # Detail page shows content-first panel, top-right Approve, and Escalate form
    get moderation_item_path(subject_type: "ShoutOut", id: second_so.id)
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("mb-panel-header", "mb-content-lead--detail", "Second Ascent shout-out", %(value="next"), moderation_escalate_path(subject_type: "ShoutOut", id: second_so.id))

    # Top-right Approve redirects 303 to next item (Channel), even under Turbo Accept header
    patch moderation_review_path(subject_type: "ShoutOut", id: second_so.id),
      params: { decision: "approve", revision: 1, status: "pending", return_to: "next" },
      headers: { "Accept" => "text/vnd.turbo-stream.html, text/html" }
    expect(response).to have_http_status(:see_other)
    expect(response).to redirect_to(moderation_item_path(subject_type: "Channel", id: channel.id))
    expect(second_so.reload.moderation_status).to eq("approved")

    # Escalate Channel from detail page
    post moderation_escalate_path(subject_type: "Channel", id: channel.id),
      params: { reason: "Verify campaign ownership", revision: 1, status: "pending", request_key: "asc-chan-esc-1" }
    expect(response).to redirect_to(moderation_queue_path)
    expect(MixingBoard::Escalation.open.where(subject: channel)).to exist
  end

  it "supports bulk review across ShoutOut, Channel, and TierLists records" do
    shout_out = create_pending_shout_out(creator: author, message: "Bulk shout-out")
    channel = Channel.create!(platform: "youtube", handle: "@bulk_channel", review_status: "pending")
    slate = TierLists::List.create!(owner: author, name: "Bulk Slate", privacy: :unreviewed)
    listed_item = slate.listed_items.create!(designation: "Elena Rivera", privacy: :unreviewed)
    own_slate = TierLists::List.create!(owner: moderator, name: "Moderator Own Slate", privacy: :unreviewed)

    sign_in moderator
    post moderation_bulk_path, params: {
      decision: "reject",
      selected_items: [ MixingBoard::BulkReview.selection_token(slate) ],
      reason: "   "
    }
    expect(response).to have_http_status(:unprocessable_content)
    expect(slate.reload).to be_unreviewed

    post moderation_bulk_path, params: {
      decision: "approve",
      selected_items: [
        MixingBoard::BulkReview.selection_token(shout_out),
        MixingBoard::BulkReview.selection_token(channel),
        MixingBoard::BulkReview.selection_token(slate),
        MixingBoard::BulkReview.selection_token(listed_item),
        MixingBoard::BulkReview.selection_token(own_slate)
      ]
    }
    expect(response).to redirect_to(moderation_queue_path)
    expect(shout_out.reload.moderation_status).to eq("approved")
    expect(channel.reload.review_status).to eq("approved")
    expect(slate.reload).to be_published
    expect(listed_item.reload).to be_published
    expect(own_slate.reload).to be_unreviewed

    reject_channel = Channel.create!(platform: "instagram", handle: "@reject_chan", review_status: "pending")
    reject_slate = TierLists::List.create!(owner: author, name: "Reject Slate", privacy: :unreviewed)
    post moderation_bulk_path, params: {
      decision: "reject",
      selected_items: [
        MixingBoard::BulkReview.selection_token(reject_channel),
        MixingBoard::BulkReview.selection_token(reject_slate)
      ],
      reason: "Off-topic campaign spam"
    }
    expect(response).to redirect_to(moderation_queue_path)
    expect(reject_channel.reload.review_status).to eq("rejected")
    expect(reject_slate.reload).to be_rejected
    expect(MixingBoard::Decision.where(subject: reject_channel, action: "reject").sole.internal_reason).to eq("Off-topic campaign spam")
    expect(MixingBoard::Decision.where(subject: reject_slate, action: "reject").sole.internal_reason).to eq("Off-topic campaign spam")
  end

  it "paginates /moderation and wires Stimulus controllers, collapse animation, and alpine theme" do
    26.times do |idx|
      Channel.create!(platform: "youtube", handle: "@paged_channel_#{idx}", review_status: "pending")
    end

    sign_in moderator
    get moderation_queue_path
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("mixing-board-queue", "mixing-board-bulk-selection", 'id="mb-bulk-form"', "mb-row--collapsing", "Next page", "mixing_board_theme")
    expect(Nokogiri::HTML(response.body).css("[data-mb-queue-row]").size).to eq(25)

    get moderation_queue_path(page: 2)
    expect(response).to have_http_status(:ok)
    expect(Nokogiri::HTML(response.body).css("[data-mb-queue-row]").size).to eq(1)
  end
end
