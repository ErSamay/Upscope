module Monitoring
  # Every check type (spec 011). Adding a type: one line here, a settings class, a checker, a form partial and copy.
  # Class names are strings, resolved with constantize when used, so load order does not matter.
  # target_kind is :url, :host (spec 012) or :none (spec 014). It decides the target field and its validator.
  # secrets_class holds encrypted request secrets (spec 016), or nil.
  module CheckTypes
    Type = Data.define(:key, :label_key, :description_key, :icon, :settings_class, :checker_class, :target_kind,
                       :secrets_class)

    ALL = [
      Type.new(key: "http", label_key: "checks.types.http.label", description_key: "checks.types.http.description",
               icon: "globe-alt", settings_class: "Check::Settings::Http", checker_class: "Monitoring::Checkers::HttpChecker",
               target_kind: :url, secrets_class: "Check::Secrets::Http"),
      Type.new(key: "keyword", label_key: "checks.types.keyword.label", description_key: "checks.types.keyword.description",
               icon: "document-magnifying-glass", settings_class: "Check::Settings::Keyword",
               checker_class: "Monitoring::Checkers::KeywordChecker", target_kind: :url, secrets_class: "Check::Secrets::Http"),
      Type.new(key: "ping", label_key: "checks.types.ping.label", description_key: "checks.types.ping.description",
               icon: "signal", settings_class: "Check::Settings::Ping", checker_class: "Monitoring::Checkers::PingChecker",
               target_kind: :host, secrets_class: nil),
      Type.new(key: "port", label_key: "checks.types.port.label", description_key: "checks.types.port.description",
               icon: "server", settings_class: "Check::Settings::Port", checker_class: "Monitoring::Checkers::PortChecker",
               target_kind: :host, secrets_class: nil),
      Type.new(key: "heartbeat", label_key: "checks.types.heartbeat.label", description_key: "checks.types.heartbeat.description",
               icon: "heart", settings_class: "Check::Settings::Heartbeat", checker_class: "Monitoring::Checkers::HeartbeatChecker",
               target_kind: :none, secrets_class: nil)
    ].freeze

    def self.find(key) = ALL.find { it.key == key.to_s }
    def self.find!(key) = find(key) || raise(KeyError, "unknown check type #{key}")
  end
end
