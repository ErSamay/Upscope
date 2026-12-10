module Alerting
  module UrlRules
    # Google Chat space incoming webhooks (spec 017).
    class GoogleChat < Base
      HOSTS = %w[chat.googleapis.com].freeze
      PATH_PREFIX = "/v1/spaces/".freeze
    end
  end
end
