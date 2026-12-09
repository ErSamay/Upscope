module Dashboard
  # One count tile on the dashboard (spec 010). A zero shows muted; a Down tile above zero gets a red edge.
  class StatusTileComponent < ViewComponent::Base
    TONES = { up: "text-up", down: "text-down", idle: "text-fg" }.freeze

    def initialize(label:, count:, tone:, href:)
      @label = label
      @count = count
      @tone = tone.to_sym
      @color = TONES.fetch(@tone) { raise ArgumentError, "Unknown tile tone: #{tone}" }
      @href = href
    end

    def call
      link_to(@href, class: classes) do
        safe_join([
          tag.span(@label, class: "block text-xs font-medium uppercase tracking-wide text-fg-muted"),
          tag.span(@count, class: "mt-1 block text-3xl font-semibold #{@count.zero? ? 'text-fg-muted' : @color}")
        ])
      end
    end

    private

    def classes
      alert = @tone == :down && @count.positive? ? " border-l-4 border-l-down" : ""
      "block rounded-xl border border-line bg-surface p-4 transition-colors hover:bg-surface-raised " \
        "focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-primary#{alert}"
    end
  end
end
