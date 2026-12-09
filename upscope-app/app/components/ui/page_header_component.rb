module Ui
  # Page title as <h1>, an optional badge next to it, and optional actions on the right.
  class PageHeaderComponent < ViewComponent::Base
    renders_one :badge
    renders_one :actions

    def initialize(title:)
      @title = title
    end

    def call
      tag.header(class: "flex flex-wrap items-center justify-between gap-4") do
        safe_join([
          tag.div(safe_join([ tag.h1(@title, class: "text-xl font-semibold text-fg"), badge ].compact),
                  class: "flex min-w-0 items-center gap-3"),
          (tag.div(actions, class: "flex items-center gap-2") if actions?)
        ].compact)
      end
    end
  end
end
