# This migration comes from shout_outs (originally 20261201080000)
class CreateShoutOutFeed < ActiveRecord::Migration[8.1]
  def change
    account_table = ShoutOuts.account_class_name.constantize.table_name

    create_table "shout_out_drafts", id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.text "message", null: false
      t.integer "lock_version", default: 0, null: false
      t.datetime "created_at", null: false
      t.datetime "updated_at", null: false
      t.uuid "author_id", null: false
      t.string "blast", default: "plain", null: false
      t.string "boom", default: "still", null: false
      t.index ["author_id"], name: "index_shout_out_drafts_on_author_id"
      t.check_constraint "blast IN ('plain', 'varsity', 'chrome', 'neon', 'jumbotron', 'comic')", name: "shout_out_drafts_supported_blast"
      t.check_constraint "boom IN ('still', 'sheen', 'beam', 'haze')", name: "shout_out_drafts_supported_boom"
    end

    create_table "shout_outs", id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.integer "draft_revision", null: false
      t.string "target_name", null: false
      t.text "message", null: false
      t.bigint "bid_cents", null: false
      t.string "payment_method", null: false
      t.string "funding_status", default: "unfunded", null: false
      t.string "moderation_status", default: "pending", null: false
      t.integer "moderation_revision", default: 1, null: false
      t.datetime "created_at", null: false
      t.datetime "updated_at", null: false
      t.uuid "created_by_id", null: false
      t.uuid "shout_out_draft_id"
      t.string "blast", default: "plain", null: false
      t.string "boom", default: "still", null: false
      t.integer "views_count", default: 0, null: false
      t.datetime "published_at"
      t.index ["created_by_id"], name: "index_shout_outs_on_created_by_id"
      t.index ["shout_out_draft_id", "draft_revision"], name: "index_shout_outs_on_shout_out_draft_id_and_draft_revision", unique: true
      t.index ["shout_out_draft_id"], name: "index_shout_outs_on_shout_out_draft_id"
      t.check_constraint "funding_status IN ('unfunded', 'reserved', 'spent', 'refunded')", name: "shout_out_funding_states"
      t.check_constraint "bid_cents > 0", name: "positive_shout_out_bid"
      t.check_constraint "blast IN ('plain', 'varsity', 'chrome', 'neon', 'jumbotron', 'comic')", name: "shout_outs_supported_blast"
      t.check_constraint "boom IN ('still', 'sheen', 'beam', 'haze')", name: "shout_outs_supported_boom"
    end

    create_table "shout_out_targets", id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid "shout_out_id"
      t.uuid "shout_out_draft_id"
      t.string "target_type"
      t.uuid "target_id"
      t.integer "position", null: false
      t.string "name"
      t.index ["shout_out_draft_id", "position"], name: "index_shout_out_targets_on_shout_out_draft_id_and_position", unique: true
      t.index ["shout_out_id", "position"], name: "index_shout_out_targets_on_shout_out_id_and_position", unique: true
      t.index ["target_type", "target_id"], name: "index_shout_out_targets_on_target"
      t.check_constraint "num_nonnulls(shout_out_id, shout_out_draft_id) = 1", name: "shout_out_targets_have_one_owner"
    end

    create_table "shout_out_boosts", id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid "shout_out_id", null: false
      t.uuid "booster_id", null: false
      t.bigint "amount_cents", null: false
      t.string "status", default: "spent", null: false
      t.string "request_key", null: false
      t.datetime "created_at", null: false
      t.datetime "updated_at", null: false
      t.bigint "returned_cents", default: 0, null: false
      t.datetime "cancelled_at"
      t.index ["booster_id"], name: "index_shout_out_boosts_on_booster_id"
      t.index ["shout_out_id", "request_key"], name: "index_shout_out_boosts_on_shout_out_id_and_request_key", unique: true
      t.index ["shout_out_id"], name: "index_shout_out_boosts_on_shout_out_id"
      t.check_constraint "amount_cents > 0 AND (status IN ('spent', 'refunded', 'cancelled'))", name: "shout_out_boost_amount_and_status"
      t.check_constraint "returned_cents >= 0 AND returned_cents <= amount_cents", name: "shout_out_boost_returned_within_amount"
    end

    create_table "shout_out_reactions", id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.string "kind", null: false
      t.datetime "created_at", null: false
      t.datetime "updated_at", null: false
      t.uuid "reactor_id", null: false
      t.uuid "shout_out_id", null: false
      t.index ["reactor_id"], name: "index_shout_out_reactions_on_reactor_id"
      t.index ["shout_out_id", "reactor_id", "kind"], unique: true
      t.index ["shout_out_id"], name: "index_shout_out_reactions_on_shout_out_id"
      t.check_constraint "kind IN ('fire', 'love', 'legend')", name: "supported_shout_out_reaction"
    end

    create_table "shout_out_views", id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.uuid "shout_out_id", null: false
      t.string "visitor_token", null: false
      t.date "viewed_on", null: false
      t.datetime "created_at", null: false
      t.index ["shout_out_id", "created_at"], name: "index_shout_out_views_on_shout_out_id_and_created_at"
      t.index ["shout_out_id", "visitor_token", "viewed_on"], name: "index_shout_out_views_once_per_visitor_per_day", unique: true
    end

    create_table "shout_out_reports", id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.string "reason", null: false
      t.text "note"
      t.string "resolution"
      t.text "decision_reason"
      t.datetime "resolved_at"
      t.datetime "created_at", null: false
      t.datetime "updated_at", null: false
      t.uuid "reporter_id"
      t.uuid "resolved_by_id"
      t.uuid "shout_out_id", null: false
      t.index ["reporter_id"], name: "index_shout_out_reports_on_reporter_id"
      t.index ["resolved_at", "shout_out_id"], name: "index_shout_out_reports_on_resolved_at_and_shout_out_id"
      t.index ["resolved_by_id"], name: "index_shout_out_reports_on_resolved_by_id"
      t.index ["shout_out_id", "reporter_id"], name: "index_shout_out_reports_on_shout_out_id_and_reporter_id", unique: true
      t.index ["shout_out_id"], name: "index_shout_out_reports_on_shout_out_id"
      t.check_constraint "reason IN ('Harassment', 'Spam', 'Off-topic', 'Other')", name: "report_reason"
      t.check_constraint "resolution IS NULL AND resolved_at IS NULL OR resolution IS NOT NULL AND (resolution IN ('kept_live', 'hidden')) AND resolved_at IS NOT NULL", name: "report_resolution"
    end

    add_foreign_key "shout_out_boosts", account_table, column: :booster_id
    add_foreign_key "shout_out_boosts", "shout_outs"
    add_foreign_key "shout_out_drafts", account_table, column: :author_id
    add_foreign_key "shout_out_reactions", account_table, column: :reactor_id, on_delete: :cascade
    add_foreign_key "shout_out_reactions", "shout_outs"
    add_foreign_key "shout_out_reports", account_table, column: "reporter_id", on_delete: :nullify
    add_foreign_key "shout_out_reports", account_table, column: "resolved_by_id", on_delete: :nullify
    add_foreign_key "shout_out_reports", "shout_outs"
    add_foreign_key "shout_out_targets", "shout_out_drafts", on_delete: :cascade
    add_foreign_key "shout_out_targets", "shout_outs", on_delete: :cascade
    add_foreign_key "shout_out_views", "shout_outs"
    add_foreign_key "shout_outs", account_table, column: "created_by_id"
    add_foreign_key "shout_outs", "shout_out_drafts", on_delete: :nullify
  end
end
