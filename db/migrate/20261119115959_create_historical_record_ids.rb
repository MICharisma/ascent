# frozen_string_literal: true

# Runs before conversion on integer databases. A prepared UUID database gets
# an empty lookup and receives the original pairs with the converted data.
class CreateHistoricalRecordIds < ActiveRecord::Migration[8.1]
  def change
    create_table :historical_record_ids, id: :uuid, default: nil do |t|
      t.string :source_table, null: false
      t.bigint :legacy_id, null: false
      t.index [ :source_table, :legacy_id ], unique: true
    end
  end
end
