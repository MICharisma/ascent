module ShoutOutTargets
  class IssueHandler < ShoutOuts::TargetHandler
    def label
      target.title
    end
  end
end
