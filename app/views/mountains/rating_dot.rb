# frozen_string_literal: true

class Views::Mountains::RatingDot < Views::Components::Base
  prop :rating, Views::Mountains::CandidateRating

  def view_template
    div(class: "rating-dot #{state}", style: "top: #{100 - @rating.slider_value / 5.0}%;",
      title: rating_tooltip, data: { role: "rating-dot" })
  end

  private

  def state
    return "unrated" unless @rating.rated?

    @rating.approved ? "approved" : "disapproved"
  end

  def rating_tooltip
    return "Not rated" unless @rating.rated?

    "Rating: #{@rating.value} (#{@rating.approved ? 'Approved' : 'Disapproved'})"
  end
end
