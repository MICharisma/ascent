# frozen_string_literal: true

# The primary key is the original record's new UUID. Only the conversion writes pairs.
class HistoricalRecordId < ApplicationRecord
  def readonly? = true

  def self.resolve(table, value)
    return value unless value.is_a?(String) && value.match?(/\A\d{1,19}\z/)

    # An earlier merge may already have removed this record before conversion.
    where(source_table: table, legacy_id: value).pick(:id) || value
  end
end
