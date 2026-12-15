json.data @channels, partial: "api/v1/alert_channels/alert_channel", as: :alert_channel
json.partial! "api/v1/shared/meta", pagy: @pagy
