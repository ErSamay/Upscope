json.extract! alert_channel, :id, :kind, :name
json.enabled alert_channel.disabled_at.nil?
json.events do
  json.down alert_channel.notify_down
  json.up alert_channel.notify_up
  json.expiry alert_channel.notify_expiry
end
