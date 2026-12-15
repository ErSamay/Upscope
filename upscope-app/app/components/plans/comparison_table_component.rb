module Plans
  # Every plan side by side, from the catalog (spec 031). The current plan is marked.
  class ComparisonTableComponent < ViewComponent::Base
    def initialize(current_key:, action: nil)
      @current_key = current_key
      @action = action
      @plans = Catalog.all
    end

    attr_reader :plans, :current_key

    def limit_value(plan, name)
      value = plan.limit(name)
      case name
      when :min_interval_seconds then Checks::IntervalLabel.duration(value)
      when :retention_months then t("plans.months", count: value)
      else number_with_delimiter(value)
      end
    end

    def price(plan)
      return t("plans.price.free") if plan.monthly_price_cents.zero?

      t("plans.price.monthly", amount: number_to_currency(plan.monthly_price_cents / 100.0, precision: 0))
    end

    def yearly(plan)
      return if plan.yearly_price_cents.zero?

      t("plans.price.yearly", amount: number_to_currency(plan.yearly_price_cents / 100.0, precision: 0))
    end

    # The button of each plan column, given by the caller (spec 032 replaces "Contact us" with checkout).
    def action_for(plan)
      @action&.call(plan)
    end
  end
end
