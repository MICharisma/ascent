# frozen_string_literal: true

module AscentMcp
  # Resolve the same references at submission and under lock at approval. An
  # existing stance can acquire evidence, never a replacement explanation.
  class Research
    attr_reader :targets

    def initialize(submission, lock: false)
      @source = submission.fetch("source").slice("url", "archived_url", "published_on", "title", "kind", "summary")
      @evidence = submission["evidence"]
      @candidate = Catalog.campaigns.lock(lock).find(submission.fetch("candidacy_id"))
      @targets = Catalog.candidacy(@candidate).stringify_keys.merge("citizen_id" => @candidate.citizen_id, "race_id" => @candidate.race_id)
      check_source!(lock)
      check_evidence!(lock) if @evidence
    end

    def publish!
      communication = @communication || Communication.create!(@source)
      communication.communication_features.find_or_create_by!(candidacy: @candidate)
      result = { communication_id: communication.id }
      return result unless @evidence

      stance = @stance || Stance.create!(candidacy: @candidate, approach: @approach, explanation: @evidence.fetch("interpretation"))
      item = stance.stance_evidences.create!(communication: communication, **@evidence.slice("relation", "quote", "offset_seconds", "interpretation"))
      result.merge(stance_id: stance.id, evidence_id: item.id)
    end

    private

    def check_source!(lock)
      @source.values_at("url", "archived_url").compact.each do |address|
        unless Communication.valid_source_url?(address)
          raise ArgumentError, "Use an HTTP or HTTPS source link without credentials."
        end
      end
      date = Date.iso8601(@source.fetch("published_on"))
      raise ArgumentError, "Supply a publication date through today." if date.future?
      @communication = Communication.lock(lock).find_by(url: @source.fetch("url"))
      return unless @communication

      unless @source.all? { |key, value| @communication[key].as_json == value }
        raise ArgumentError, "This URL already has different source details. Use its published metadata."
      end
      if !@evidence && @communication.communication_features.exists?(candidacy: @candidate)
        raise ArgumentError, "This publication already features the candidacy."
      end
    rescue Date::Error
      raise ArgumentError, "Supply a valid publication date in YYYY-MM-DD format."
    end

    def check_evidence!(lock)
      unless @evidence["quote"].present? || @evidence["offset_seconds"]
        raise ArgumentError, "Provide a short exact quote or the timestamp in seconds."
      end
      if @communication&.duration_seconds && @evidence["offset_seconds"].to_i >= @communication.duration_seconds
        raise ArgumentError, "The timestamp is outside the recording."
      end
      @approach = Approach.lock(lock).find(@evidence.fetch("approach_id"))
      @targets.merge!(Catalog.approach(@approach).stringify_keys)
      @stance = @candidate.stances.lock(lock).find_by(approach: @approach)
      if @stance
        unless @stance.id == @evidence["stance_id"]
          raise ArgumentError, "Inspect this candidacy and approach, then pass the existing stance_id."
        end
        @targets.merge!("stance_id" => @stance.id, "explanation" => @stance.explanation)
        if @communication && @stance.stance_evidences.exists?(communication: @communication)
          raise ArgumentError, "This source is already evidence for the stance."
        end
      elsif @evidence["stance_id"] || @evidence["relation"] != "states"
        raise ArgumentError, "Only states can introduce a stance. Check the candidacy and approach."
      end
    end
  end
end
