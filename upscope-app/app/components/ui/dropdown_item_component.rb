module Ui
  # One entry in Ui::DropdownComponent. A link, a button, or a delete form.
  class DropdownItemComponent < ViewComponent::Base
    BASE = "flex w-full items-center gap-2 rounded-md px-3 py-2 text-left text-sm " \
           "hover:bg-line focus:bg-line focus:outline-none"

    TONES = {
      default: "text-fg",
      danger: "text-down"
    }.freeze

    # params: extra form params for a button_to item. data: data attributes, for example to open a modal.
    # new_tab: opens a link in a new tab (spec 021, public status pages).
    def initialize(label:, href: nil, method: nil, tone: :default, icon: nil, params: {}, data: {}, new_tab: false)
      @label = label
      @new_tab = new_tab
      @params = params
      @data = data
      @href = href
      @method = method&.to_sym
      @tone = TONES.fetch(tone.to_sym) { raise ArgumentError, "Unknown dropdown item tone: #{tone}" }
      @icon = icon
    end

    def call
      if @method && @method != :get
        button_to(@href, method: @method, params: @params, class: classes, role: "menuitem", tabindex: "-1",
                         data: @data, form: { class: "contents" }) { inner }
      elsif @href
        link_to(inner, @href, class: classes, role: "menuitem", tabindex: "-1", data: @data,
                              **(@new_tab ? { target: "_blank", rel: "noopener" } : {}))
      else
        tag.button(inner, type: "button", class: classes, role: "menuitem", tabindex: "-1", data: @data)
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
