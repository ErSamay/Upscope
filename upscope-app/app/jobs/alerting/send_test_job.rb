module Alerting
  # "Send test" on the Integrations page (spec 017). Sends a test message straight through the sender
  # (no delivery row), keeps the result in the cache for 2 minutes and shows it to the user as a flash.
  # A successful test turns a disabled channel back on.
  class SendTestJob < ApplicationJob
    queue_as :alerts

    discard_on ActiveRecord::RecordNotFound

    def self.cache_key(channel_id, user_id) = "alerting/test/#{channel_id}/#{user_id}"

    def perform(channel_id, user_id)
      channel = AlertChannel.find(channel_id)
      user = User.find(user_id)
      result = send_test(channel)
      Rails.cache.write(self.class.cache_key(channel.id, user.id), result, expires_in: 2.minutes)
      notify(user, result)
    end

    private

    def send_test(channel)
      sender = Channels.for(channel.kind).new(channel: channel, message: MessageBuilder.test(channel))
      if channel.telegram? && channel.chat_id.blank?
        return { ok: false, message: I18n.t("dashboard.alert_channels.tests.not_linked") }
      end

      response = sender.deliver!
      channel.enable!
      # The webhook test shows the status the endpoint answered (spec 018).
      key = channel.webhook? ? "sent_status" : "sent"
      { ok: true, message: I18n.t("dashboard.alert_channels.tests.#{key}", name: channel.name, status: response.try(:status)) }
    rescue DeliveryError, ChannelGone => error
      { ok: false, message: I18n.t("dashboard.alert_channels.tests.failed", name: channel.name, error: error.message) }
    end

    def notify(user, result)
      flash = result[:ok] ? { notice: result[:message] } : { alert: result[:message] }
      Turbo::StreamsChannel.broadcast_append_to([ user, :notifications ], target: "notifications",
                                                                          html: ApplicationController.render(Ui::FlashComponent.new(flash: flash, inline: true, id: nil), layout: false))
    end
  end
end
