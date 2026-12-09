module Ui
  # One entry in Ui::DropdownComponent. A link, a button, or a delete form.
  class DropdownItemComponent < ViewComponent::Base
    BASE = "flex w-full items-center gap-2 rounded-md px-3 py-2 text-left text-sm " \
           "hover:bg-line focus:bg-line focus:outline-none"

    TONES = {
      default: "text-fg",
      danger: "text-down"
    }.freeze

    def initialize(label:, href: nil, method: nil, tone: :default, icon: nil)
      @label = label
      @href = href
      @method = method&.to_sym
      @tone = TONES.fetch(tone.to_sym) { raise ArgumentError, "Unknown dropdown item tone: #{tone}" }
      @icon = icon
    end

    def call
      if @method && @method != :get
        button_to(@href, method: @method, class: classes, role: "menuitem", tabindex: "-1", form: { class: "contents" }) { inner }
      elsif @href
        link_to(inner, @href, class: classes, role: "menuitem", tabindex: "-1")
      else
        tag.button(inner, type: "button", class: classes, role: "menuitem", tabindex: "-1")
      end
    end

    private

    def classes
      "#{BASE} #{@tone}"
    end

    def inner
      icon = render(Ui::IconComponent.new(name: @icon, size: 16)) if @icon
      safe_join([ icon, @label ].compact)
    end
  end
end
