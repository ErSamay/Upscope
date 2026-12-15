module Plans
  # The plans of config/plans.yml (spec 031), loaded once and frozen. Unknown limit or feature names raise KeyError,
  # so a typo fails loudly in tests.
  module Catalog
    LIMITS = %i[monitors min_interval_seconds login_seats notify_seats status_pages retention_months].freeze
    FEATURES = %i[api monthly_reports custom_domain remove_branding status_page_password subscribers webhooks
                  custom_http maintenance_windows sla_policies multi_location].freeze
    DEFAULT_KEY = "free"

    Plan = Data.define(:key, :name, :position, :limits, :features, :monthly_price_cents, :yearly_price_cents) do
      def feature?(name)
        raise KeyError, "unknown plan feature #{name}" unless FEATURES.include?(name.to_sym)

        features.include?(name.to_sym)
      end

      def limit(name)
        limits.fetch(name.to_sym) { raise KeyError, "unknown plan limit #{name}" }
      end
    end

    def self.all
      @all ||= load_plans
    end

    def self.keys = all.map(&:key)
    def self.default = find!(DEFAULT_KEY)

    def self.find!(key)
      all.find { it.key == key.to_s } || raise(KeyError, "unknown plan #{key}")
    end

    # Plan keys that have a feature, for SQL filters such as "accounts on a plan with custom domains".
    def self.keys_with(feature)
      all.select { it.feature?(feature) }.map(&:key)
    end

    def self.load_plans
      raw = YAML.load_file(Rails.root.join("config/plans.yml"), symbolize_names: true)
      raw.map do |key, plan|
        Plan.new(key: key.to_s, name: plan.fetch(:name), position: plan.fetch(:position), limits: plan.fetch(:limits).freeze,
                 features: plan.fetch(:features).map(&:to_sym).freeze,
                 monthly_price_cents: plan.fetch(:monthly_price_cents), yearly_price_cents: plan.fetch(:yearly_price_cents))
      end.sort_by(&:position).freeze
    end
    private_class_method :load_plans
  end
end
