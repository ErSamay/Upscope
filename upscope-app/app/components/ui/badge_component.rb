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
      primary: "bg-primary/15 text-fg ring-primary/40",
      # Tag colors (spec 025), Tag::COLORS.
      gray: "bg-tag-gray/15 text-tag-gray ring-tag-gray/30",
      red: "bg-tag-red/15 text-tag-red ring-tag-red/30",
      amber: "bg-tag-amber/15 text-tag-amber ring-tag-amber/30",
      green: "bg-tag-green/15 text-tag-green ring-tag-green/30",
      blue: "bg-tag-blue/15 text-tag-blue ring-tag-blue/30",
      indigo: "bg-tag-indigo/15 text-tag-indigo ring-tag-indigo/30",
      pink: "bg-tag-pink/15 text-tag-pink ring-tag-pink/30"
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
