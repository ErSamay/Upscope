module Ui
  # Colored dot for a check status (spec 000, section 7.1), with a screen reader label.
  class StatusDotComponent < ViewComponent::Base
    COLORS = {
      pending: "bg-idle",
      up: "bg-up",
      verifying: "bg-warn",
      down: "bg-down",
      paused: "bg-idle",
      maintenance: "bg-info"
    }.freeze

    def initialize(status:, pulse: false)
      @status = status.to_sym
      @color = COLORS.fetch(@status) { raise ArgumentError, "Unknown status: #{status}" }
      @pulse = pulse
    end

    def call
      tag.span(class: "relative inline-flex size-2.5 shrink-0") do
        safe_join([ ping, tag.span(class: "relative inline-flex size-2.5 rounded-full #{@color}"), label ].compact)
      end
    end

    private

    def ping
      tag.span(class: "absolute inline-flex size-full animate-ping rounded-full opacity-60 #{@color}") if @pulse
    end

    def label
      tag.span(I18n.t("ui.status.#{@status}"), class: "sr-only")
    end
  end
end
