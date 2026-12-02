# This migration comes from shout_outs (originally 20261201090000)
class RelaxShoutOutConstraints < ActiveRecord::Migration[8.1]
  def change
    remove_check_constraint :shout_out_drafts, name: "shout_out_drafts_supported_blast", if_exists: true
    remove_check_constraint :shout_out_drafts, name: "shout_out_drafts_supported_boom", if_exists: true

    remove_check_constraint :shout_outs, name: "shout_out_funding_states", if_exists: true
    remove_check_constraint :shout_outs, name: "positive_shout_out_bid", if_exists: true
    remove_check_constraint :shout_outs, name: "shout_outs_supported_blast", if_exists: true
    remove_check_constraint :shout_outs, name: "shout_outs_supported_boom", if_exists: true

    remove_check_constraint :shout_out_targets, name: "shout_out_targets_have_one_owner", if_exists: true

    remove_check_constraint :shout_out_boosts, name: "shout_out_boost_amount_and_status", if_exists: true
    remove_check_constraint :shout_out_boosts, name: "shout_out_boost_returned_within_amount", if_exists: true

    remove_check_constraint :shout_out_reactions, name: "supported_shout_out_reaction", if_exists: true

    remove_check_constraint :shout_out_reports, name: "report_reason", if_exists: true
    remove_check_constraint :shout_out_reports, name: "report_resolution", if_exists: true

    change_column_default :shout_outs, :bid_cents, from: nil, to: 0
    change_column_null :shout_outs, :payment_method, true
  end
end
