module Dashboard
  module AlertChannels
    # "Get a new link" for a Telegram channel (spec 017). Links expire after an hour.
    class TelegramLinksController < BaseController
      def create
        channel = authorize Current.account.alert_channels.telegram.find(params[:alert_channel_id]), :update?
        channel.new_link_code!
        redirect_to edit_alert_channel_path(channel), notice: t(".success"), status: :see_other
      end
    end
  end
end
