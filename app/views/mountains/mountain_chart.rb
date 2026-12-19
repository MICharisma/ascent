# frozen_string_literal: true

class Views::Mountains::MountainChart < Views::ApplicationView
  def initialize(ratings: [], baseline: nil, editable: false)
    @ratings = ratings
    @baseline = baseline
    @editable = editable
  end

  def view_template
    if block_given?
      @ratings = []
      yield self
    end

    div(class: chart_classes, data: chart_data) do
      YAxisLabels()
      div(class: "chart-content") do
        BaselineIndicator(baseline_value: baseline_value, baseline_set: baseline_set?, editable: @editable) if show_baseline?
        candidate_columns
      end
    end
  end

  def candidacy(candidacy, rating: nil, approved: false, has_rating: !rating.nil?)
    @ratings << Views::Mountains::CandidateRating.new(candidacy, (rating if has_rating), approved)
    nil
  end

  private

  def candidate_columns
    ids = @ratings.map { |rating| rating.candidacy.id }
    counts = Stance.where(candidacy_id: ids).group(:candidacy_id).count
    div(class: "candidate-columns") do
      @ratings.each_with_index do |rating, index|
        CandidateColumn(rating: rating, stance_count: counts.fetch(rating.candidacy.id, 0), left_edge: index.zero?, editable: @editable)
      end
    end
  end

  def baseline_value
    @baseline || (Mountain::DEFAULT_BASELINE if @editable)
  end

  def show_baseline?
    @editable || @baseline.present?
  end

  def baseline_set?
    @baseline.present?
  end

  def chart_classes
    classes = [ "mountain-chart" ]
    classes << "editable" if @editable
    classes.join(" ")
  end

  def chart_data
    range = {
      controller: "mountain-range",
      "mountain-range-baseline-value": baseline_value,
      "mountain-range-baseline-set-value": baseline_set?,
      action: "mountain-editor:rated->mountain-range#rate mountain-editor:baseline-moved->mountain-range#moveBaseline"
    }
    return range unless @editable

    range.merge("mountain-editor-target": "chart")
  end
end
