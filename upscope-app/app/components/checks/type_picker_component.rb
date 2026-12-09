module Checks
  # The "New monitor" type picker (spec 011): one card per Monitoring::CheckTypes entry, in its order.
  class TypePickerComponent < ViewComponent::Base
    def call
      tag.ul(safe_join(Monitoring::CheckTypes::ALL.map { |type| card(type) }), class: "grid gap-4 sm:grid-cols-2")
    end

    private

    def card(type)
      tag.li do
        link_to(helpers.new_check_path(kind: type.key), class: CARD) do
          safe_join([
            tag.span(render(Ui::IconComponent.new(name: type.icon, size: 24)), class: "rounded-lg bg-surface-raised p-2 text-primary"),
            tag.span(class: "min-w-0") do
              safe_join([ tag.span(t(type.label_key), class: "block font-medium text-fg"),
                          tag.span(t(type.description_key), class: "mt-1 block text-sm text-fg-muted") ])
            end
          ])
        end
      end
    end

    CARD = "flex h-full items-start gap-4 rounded-xl border border-line bg-surface p-5 transition-colors " \
           "hover:border-primary hover:bg-surface-raised focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-primary".freeze
  end
end
