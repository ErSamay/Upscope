module Dashboard
  # One sidebar link with an icon and a label.
  class NavItemComponent < ViewComponent::Base
    BASE = "relative flex items-center gap-3 rounded-md px-3 py-2 text-sm font-medium transition-colors " \
           "focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-primary"
    ACTIVE = "bg-surface-raised text-fg before:absolute before:inset-y-1.5 before:left-0 before:w-0.5 " \
             "before:rounded-full before:bg-primary"
    INACTIVE = "text-fg-muted hover:bg-surface-raised hover:text-fg"

    def initialize(item:, active:)
      @item = item
      @active = active
    end

    def call
      link_to(helpers.public_send(@item.path_helper), class: "#{BASE} #{@active ? ACTIVE : INACTIVE}",
                                                       "aria-current": (@active ? "page" : nil)) do
        safe_join([ render(Ui::IconComponent.new(name: @item.icon, size: 20)), t(@item.label_key) ])
      end
    end
  end
end
