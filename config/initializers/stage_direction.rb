if StageDirection::Staging.enabled?
  StageDirection::Staging.configure do |request|
    request.env["warden"]&.user(:voter)&.admin?
  end
end
