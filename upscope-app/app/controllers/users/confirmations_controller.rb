module Users
  class ConfirmationsController < Devise::ConfirmationsController
    include AuthRateLimited

    layout "auth"
    auth_rate_limit to: 5, within: 10.minutes

    protected

    def after_confirmation_path_for(_resource_name, _resource)
      new_user_session_path
    end
  end
end
