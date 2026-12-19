# frozen_string_literal: true

class Views::Mountains::CandidateRating < Data.define(:candidacy, :value, :approved)
  # An untouched slider and a zero rating sit at the same point. Only the latter submits zero.
  def rated? = !value.nil?
  def slider_value = value || 0
  def input_id = "rating-input-#{candidacy.id}"

  def row_state
    return "unrated" unless rated?

    approved ? "approved" : "not-approved"
  end
end
