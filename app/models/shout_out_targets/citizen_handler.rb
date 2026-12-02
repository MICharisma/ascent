module ShoutOutTargets
  class CitizenHandler < ShoutOuts::TargetHandler
    def label
      target.display_name
    end

    def available?
      !target.fictional?
    end
  end
end
