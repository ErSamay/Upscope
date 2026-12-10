module Alerting
  module UrlRules
    # Discord channel webhooks (spec 017).
    class Discord < Base
      HOSTS = %w[discord.com discordapp.com ptb.discord.com canary.discord.com].freeze
      PATH_PREFIX = "/api/webhooks/".freeze
    end
  end
end
