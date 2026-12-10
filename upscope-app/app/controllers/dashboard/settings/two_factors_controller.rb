module Dashboard
  module Settings
    # Set up and turn off 2FA (spec 027). The secret being set up lives only in the encrypted session
    # until a code proves the app has it.
    class TwoFactorsController < BaseController
      ISSUER = "Upscope".freeze

      def new
        authorize :profile, :update?
        return redirect_to(settings_security_path) if Current.user.two_factor_enabled?

        session[:pending_otp_secret] ||= User.generate_otp_secret
        load_setup
      end

      def create
        authorize :profile, :update?
        codes = Accounts::EnableTwoFactor.new(user: Current.user, secret: session[:pending_otp_secret], code: params[:code]).call
        if codes
          session.delete(:pending_otp_secret)
          show_backup_codes(codes)
        else
          return redirect_to(settings_security_path) if session[:pending_otp_secret].blank?

          load_setup
          flash.now[:alert] = t(".invalid")
          render :new, status: :unprocessable_content
        end
      end

      def destroy
        authorize :profile, :update?
        error = Accounts::DisableTwoFactor.new(user: Current.user, password: params[:password], code: params[:code]).call
        if error
          redirect_to settings_security_path, alert: t(".errors.#{error}"), status: :see_other
        else
          redirect_to settings_security_path, notice: t(".success"), status: :see_other
        end
      end

      private

      def load_setup
        @secret = session[:pending_otp_secret]
        uri = Current.user.otp_provisioning_uri(Current.user.email, issuer: ISSUER, otp_secret: @secret)
        @qr_svg = RQRCode::QRCode.new(uri).as_svg(module_size: 4, use_path: true, viewbox: true, svg_attributes: { class: "size-48" })
      end

      def show_backup_codes(codes)
        response.headers["Cache-Control"] = "no-store"
        @codes = codes
        render :backup_codes
      end
    end
  end
end
