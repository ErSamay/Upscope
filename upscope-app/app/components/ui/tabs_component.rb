module Ui
  # Link tabs. One tab is active. Add tabs with `with_tab(label:, href:, active:)`.
  class TabsComponent < ViewComponent::Base
    BASE = "-mb-px border-b-2 px-1 pb-3 text-sm font-medium transition-colors " \
           "focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-primary"
    ACTIVE = "border-primary text-fg"
    INACTIVE = "border-transparent text-fg-muted hover:border-line hover:text-fg"

    renders_many :tabs, lambda { |label:, href:, active: false|
      link_to(label, href, class: "#{BASE} #{active ? ACTIVE : INACTIVE}", "aria-current": (active ? "page" : nil))
    }

    def initialize(label:)
      @label = label
    end

    def call
      tag.nav(safe_join(tabs), class: "flex gap-6 border-b border-line", "aria-label": @label)
    end
  end
end
