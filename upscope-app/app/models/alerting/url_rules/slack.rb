module Alerting
  module UrlRules
    # Slack incoming webhooks (spec 017).
    class Slack < Base
      HOSTS = %w[hooks.slack.com].freeze
      PATH_PREFIX = "/services/".freeze
    end
  end
end
