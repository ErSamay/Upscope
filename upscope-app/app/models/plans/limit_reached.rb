module Plans
  # Raised when an action does not fit the workspace's plan (spec 031). The dashboard shows the message as an
  # alert; the API answers 403 plan_limit.
  class LimitReached < StandardError
    attr_reader :key

    def initialize(key, message = nil)
      @key = key.to_sym
      super(message || I18n.t("plans.limit_reached.#{@key}", default: I18n.t("plans.limit_reached.feature", feature: I18n.t("plans.labels.#{@key}"))))
    end
  end
end
