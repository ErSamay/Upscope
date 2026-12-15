module Plans
  # Every plan question of a workspace (spec 031): features, limits and what is left.
  class Gate
    COUNTED = %i[monitors login_seats notify_seats status_pages].freeze

    def initialize(account)
      @account = account
    end

    def plan
      @plan ||= Catalog.find!(@account.plan_key)
    end

    def feature?(name) = plan.feature?(name)
    def limit(name) = plan.limit(name)

    def usage
      @usage ||= Usage.new(@account)
    end

    def remaining(limit_name)
      (limit(limit_name) - usage.for(limit_name)).clamp(0..)
    end

    def allowed_intervals
      Check::INTERVALS.select { it >= limit(:min_interval_seconds) }
    end

    # Raises LimitReached when one more of a counted limit, or the feature, is not allowed.
    def check!(name, adding: 1)
      name = name.to_sym
      if COUNTED.include?(name)
        raise LimitReached.new(name, I18n.t("plans.limit_reached.#{name}", count: limit(name), left: remaining(name))) if remaining(name) < adding
      elsif !feature?(name)
        raise LimitReached, name
      end
      true
    end
  end
end
