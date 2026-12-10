module Alerting
  # Absolute links for alerts, with the host emails use (spec 017).
  module Urls
    def self.incident(incident) = helpers.incident_url(incident, **options)

    def self.check(check) = helpers.check_url(check, **options)

    def self.integrations = helpers.alert_channels_url(**options)

    # The incidents of an alert storm (spec 020).
    def self.storm(storm) = helpers.incidents_url(storm_id: storm.id, **options)

    def self.helpers = Rails.application.routes.url_helpers

    def self.options = Rails.application.config.action_mailer.default_url_options.to_h
  end
end
