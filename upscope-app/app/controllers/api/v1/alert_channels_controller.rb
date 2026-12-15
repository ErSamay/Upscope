module Api
  module V1
    # Alert channels without their configuration or secrets (spec 030).
    class AlertChannelsController < BaseController
      def index
        @channels = paginate(Current.account.alert_channels.ordered)
      end

      def show
        @channel = Current.account.alert_channels.find(params[:id])
      end
    end
  end
end
