module Dashboard
  module AlertChannels
    # "Send test" (spec 017). The job sends it and shows the result as a live flash.
    class TestsController < BaseController
      def create
        channel = authorize Current.account.alert_channels.find(params[:alert_channel_id]), :test?
        Alerting::SendTestJob.perform_later(channel.id, Current.user.id)
        redirect_back_or_to alert_channels_path, notice: t(".queued"), status: :see_other
      end
    end
  end
end
