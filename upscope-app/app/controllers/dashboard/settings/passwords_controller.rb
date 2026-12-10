module Dashboard
  module Settings
    # Change password (spec 027). Devise keeps part of the password salt in each session, so every other
    # session stops working; this one is kept with bypass_sign_in.
    class PasswordsController < BaseController
      def update
        authorize :profile, :update?
        @user = Current.user
        if @user.update_with_password(params.expect(user: %i[current_password password password_confirmation]))
          bypass_sign_in(@user)
          redirect_to settings_security_path, notice: t(".success"), status: :see_other
        else
          render "dashboard/settings/securities/show", status: :unprocessable_content
        end
      end
    end
  end
end
