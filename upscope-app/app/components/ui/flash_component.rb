module Ui
  # Renders flash[:notice] as success and flash[:alert] as error. Each message can be closed.
  # Floats at the top right by default. `inline: true` keeps it in the page flow (dashboard layout).
  class FlashComponent < ViewComponent::Base
    CONTAINERS = {
      floating: "pointer-events-none fixed inset-x-0 top-4 z-50 flex flex-col items-center gap-2 px-4 sm:items-end",
      inline: "flex flex-col gap-2"
    }.freeze

    KINDS = {
      notice: { icon: "check-circle", role: "status", border: "border-up/40", icon_class: "text-up" },
      alert: { icon: "x-circle", role: "alert", border: "border-down/40", icon_class: "text-down" }
    }.freeze

    # id: nil for a flash added to the page later (spec 017 notifications), so ids stay unique.
    def initialize(flash:, inline: false, id: "flash")
      @id = id
      @flash = flash
      @container = CONTAINERS.fetch(inline ? :inline : :floating)
    end

    def render?
      messages.any?
    end

    private

    def messages
      @messages ||= KINDS.keys.flat_map do |kind|
        Array(@flash[kind]).compact_blank.map { |message| [ kind, message.to_s ] }
      end
    end
  end
end
