module Ui
  # Button or link styled as a button.
  class ButtonComponent < ViewComponent::Base
    BASE = "inline-flex items-center justify-center gap-2 rounded-md font-medium transition-colors " \
           "focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-primary"

    VARIANTS = {
      primary: "bg-primary text-fg hover:bg-primary-hover",
      secondary: "bg-surface-raised text-fg ring-1 ring-inset ring-line hover:bg-line",
      danger: "bg-down text-fg hover:bg-down/85",
      ghost: "text-fg-muted hover:bg-surface-raised hover:text-fg"
    }.freeze

    SIZES = {
      sm: "px-2.5 py-1.5 text-xs",
      md: "px-3.5 py-2 text-sm"
    }.freeze

    DISABLED = "cursor-not-allowed opacity-50"
    ICON_SIZES = { sm: 16, md: 18 }.freeze

    def self.classes(variant: :primary, size: :md, disabled: false)
      variant_class = VARIANTS.fetch(variant.to_sym) { raise ArgumentError, "Unknown button variant: #{variant}" }
      size_class = SIZES.fetch(size.to_sym) { raise ArgumentError, "Unknown button size: #{size}" }
      [ BASE, variant_class, size_class, (DISABLED if disabled) ].compact.join(" ")
    end

    def initialize(label:, variant: :primary, size: :md, href: nil, type: :button, icon: nil, disabled: false, **html)
      @label = label
      @size = size.to_sym
      @href = href
      @type = type
      @icon = icon
      @disabled = disabled
      @html = html
      @classes = [ self.class.classes(variant:, size:, disabled:), html.delete(:class) ].compact.join(" ")
    end

    def call
      @href ? link : button
    end

    private

    def link
      if @disabled
        tag.a(inner, class: @classes, "aria-disabled": "true", **@html)
      else
        tag.a(inner, href: @href, class: @classes, **@html)
      end
    end

    def button
      tag.button(inner, type: @type, disabled: @disabled, class: @classes, **@html)
    end

    def inner
      icon = render(Ui::IconComponent.new(name: @icon, size: ICON_SIZES.fetch(@size))) if @icon
      safe_join([ icon, @label ].compact)
    end
  end
end
