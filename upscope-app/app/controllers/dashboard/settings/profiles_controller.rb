module Dashboard
  module Settings
    # Profile: name and timezone, email change with reconfirmation (Devise), and the "Delete my user" card (spec 027).
    class ProfilesController < BaseController
      def show
        authorize :profile
        @user = Current.user
      end

      def update
        authorize :profile
        @user = Current.user
        case params[:section]
        when "email" then change_email
        when "cancel_email" then cancel_email
        else update_profile
        end
      end

      private

      def update_profile
        if @user.update(params.expect(user: %i[name timezone]))
          redirect_to settings_profile_path, notice: t(".saved"), status: :see_other
        else
          render :show, status: :unprocessable_content
        end
      end

      # Devise reconfirmable keeps the old email until the link sent to the new one is opened.
      def change_email
        attrs = params.expect(user: %i[email current_password])
        if !@user.valid_password?(attrs[:current_password].to_s)
          @user.errors.add(:current_password, :invalid)
          render :show, status: :unprocessable_content
        elsif @user.update(email: attrs[:email])
          redirect_to settings_profile_path, notice: t(".email_sent", email: @user.unconfirmed_email || @user.email), status: :see_other
        else
          render :show, status: :unprocessable_content
        end
      end

      def cancel_email
        @user.update!(unconfirmed_email: nil)
        redirect_to settings_profile_path, notice: t(".email_cancelled"), status: :see_other
      end
    end
  end
end
