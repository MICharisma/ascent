class ShoutOutsBaseController < ApplicationController
  skip_before_action :authorize_action_policy_resource!
  skip_verify_authorized
end
