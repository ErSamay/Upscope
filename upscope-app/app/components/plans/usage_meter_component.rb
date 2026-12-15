module Plans
  # "12 of 50" with a bar (spec 031). The bar turns warn at 90% and down when over the limit.
  class UsageMeterComponent < ViewComponent::Base
    def initialize(label:, used:, limit:)
      @label = label
      @used = used
      @limit = limit
    end

    def call
      tag.div(class: "space-y-1.5", data: { testid: "usage-meter" }) do
        safe_join([
          tag.div(class: "flex items-baseline justify-between gap-3 text-sm") do
            safe_join([ tag.span(@label, class: "text-fg"), tag.span(t("plans.usage.of", used: @used, limit: @limit), class: "text-fg-muted") ])
          end,
          tag.div(class: "h-1.5 w-full overflow-hidden rounded-full bg-line", aria: { hidden: true }) do
            tag.div(class: "h-full rounded-full #{color}", style: "width: #{(ratio * 100).round}%")
          end
        ])
      end
    end

    private

    def ratio
      return 1.0 if @limit.zero? && @used.positive?
      return 0.0 if @limit.zero?

      [ @used.to_f / @limit, 1.0 ].min
    end

    def color
      return "bg-down" if @used > @limit
      return "bg-warn" if ratio >= 0.9

      "bg-primary"
    end
  end
end
