ShoutOuts.account_class_name = "Voter"
ShoutOuts.controller_class_name = "ShoutOutsBaseController"
ShoutOuts.funding_mode = :unfunded
ShoutOuts.web_adapter = -> { AscentShoutOutWeb }

Rails.application.config.to_prepare do
  ShoutOuts::TargetHandler.registry = {
    "Citizen" => ShoutOutTargets::CitizenHandler,
    "Issue" => ShoutOutTargets::IssueHandler,
    "Stance" => ShoutOutTargets::StanceHandler
  }.freeze
end
