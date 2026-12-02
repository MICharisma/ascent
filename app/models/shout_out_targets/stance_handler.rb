module ShoutOutTargets
  class StanceHandler < ShoutOuts::TargetHandler
    def label
      target.name
    end

    def available?
      !target.candidacy.citizen.fictional?
    end
  end
end
