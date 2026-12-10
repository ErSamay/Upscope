module Dashboard
  module AlertChannels
    # "Rotate secret" on a webhook channel (spec 018). The old secret stops working at once.
    class SigningSecretsController < BaseController
      def create
        channel = authorize Current.account.alert_channels.webhook.find(params[:alert_channel_id]), :update?
        channel.rotate_signing_secret!
        redirect_to edit_alert_channel_path(channel), notice: t(".success"), status: :see_other
      end
    end
  end
end
