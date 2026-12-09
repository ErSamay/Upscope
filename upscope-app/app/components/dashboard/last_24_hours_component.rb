module Dashboard
  # "Last 24 hours" card (spec 010). stats is Dashboard::Overview::Last24Hours.
  class Last24HoursComponent < ViewComponent::Base
    def initialize(stats:)
      @stats = stats
    end

    def call
      render(Ui::CardComponent.new(title: t("dashboard.last_24_hours.title"))) do
        tag.dl(safe_join(rows.map { |label, value, value_class| row(label, value, value_class) }), class: "divide-y divide-line text-sm")
      end
    end

    private

    def rows
      [
        [ t("dashboard.last_24_hours.uptime"), Monitoring::UptimeFormat.call(@stats.uptime), Monitoring::UptimeFormat.text_color(@stats.uptime) ],
        [ t("dashboard.last_24_hours.incidents"), @stats.incidents_count, "text-fg" ],
        [ t("dashboard.last_24_hours.affected"), @stats.affected_count, "text-fg" ],
        [ t("dashboard.last_24_hours.downtime"), downtime, "text-fg" ]
      ]
    end

    def downtime
      @stats.downtime_seconds.zero? ? t("dashboard.last_24_hours.none") : Incidents::DurationLabel.call(@stats.downtime_seconds)
    end

    def row(label, value, value_class)
      tag.div(class: "flex items-center justify-between gap-4 py-2.5") do
        safe_join([ tag.dt(label, class: "text-fg-muted"), tag.dd(value, class: "font-medium #{value_class}") ])
      end
    end
  end
end
