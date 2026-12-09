module Users
  # Sign up only (new and create). Creates a user, an account and an owner membership together.
  class RegistrationsController < Devise::RegistrationsController
    include AuthRateLimited

    layout "auth"
    auth_rate_limit to: 5, within: 10.minutes

    before_action :configure_sign_up_params, only: :create

    protected

    def build_resource(hash = {})
      super
      resource.timezone = TimezoneValidator::FALLBACK unless TimezoneValidator.valid?(resource.timezone)
      Accounts::BuildOwnerAccount.new(resource).call
    end

    def after_inactive_sign_up_path_for(_resource)
      new_user_session_path
    end

    private

    def configure_sign_up_params
      devise_parameter_sanitizer.permit(:sign_up, keys: %i[name timezone])
    end
  end
end
