# Small helpers for the Integrations page (spec 017).
module AlertChannelsHelper
  # "Down, Up, Expiry", or "None".
  def alert_channel_events(channel)
    events = { notify_down: "down", notify_up: "up", notify_expiry: "expiry" }.filter_map do |column, key|
      t("dashboard.alert_channels.events.#{key}") if channel.public_send(column)
    end
    events.any? ? events.join(", ") : t("dashboard.alert_channels.events.none")
  end
end
