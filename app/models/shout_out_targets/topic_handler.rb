module ShoutOutTargets
  class TopicHandler < ShoutOuts::TargetHandler
    def label
      target.title
    end
  end
end
