ShoutOuts.account_class_name = "Voter"
ShoutOuts.controller_class_name = "ShoutOutsBaseController"
ShoutOuts.funding_mode = :unfunded
ShoutOuts.blasts = %w[plain daybreak signpost granite baseline broadside]
ShoutOuts.booms = %w[still trail butterfly contours]
ShoutOuts.post_extension_name = "MixingBoard::ShoutOutExtension"
ShoutOuts.report_adapter = -> { MixingBoard::ShoutOutReportAdapter }
ShoutOuts.web_adapter = -> { AscentShoutOutWeb }

Rails.application.config.to_prepare do
  ShoutOuts::TargetHandler.registry = {
    "Citizen" => ShoutOutTargets::CitizenHandler,
    "Topic" => ShoutOutTargets::TopicHandler,
    "Issue" => ShoutOutTargets::IssueHandler,
    "Stance" => ShoutOutTargets::StanceHandler
  }.freeze
end

Rails.application.config.to_prepare do
  ShoutOutDraft.normalizes :message, with: PlainText::NORMALIZER
  ShoutOut.normalizes :message, with: PlainText::NORMALIZER
end
