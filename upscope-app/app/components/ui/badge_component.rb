module Ui
  # Small colored label, for example a check status or a plan name.
  class BadgeComponent < ViewComponent::Base
    BASE = "inline-flex items-center rounded-md px-2 py-0.5 text-xs font-medium ring-1 ring-inset"

    TONES = {
      neutral: "bg-surface-raised text-fg-muted ring-line",
      up: "bg-up/10 text-up ring-up/30",
      down: "bg-down/10 text-down ring-down/30",
      warn: "bg-warn/10 text-warn ring-warn/30",
      info: "bg-info/10 text-info ring-info/30",
      primary: "bg-primary/15 text-fg ring-primary/40"
    }.freeze

    def initialize(label:, tone: :neutral)
      @label = label
      @tone = TONES.fetch(tone.to_sym) { raise ArgumentError, "Unknown badge tone: #{tone}" }
    end

    def call
      tag.span(@label, class: "#{BASE} #{@tone}")
    end
  end
end
