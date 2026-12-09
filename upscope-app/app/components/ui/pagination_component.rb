module Ui
  # Themed wrapper around pagy's series_nav. Renders nothing when there is one page.
  # Styles live in app/assets/stylesheets/components/pagination.css.
  class PaginationComponent < ViewComponent::Base
    def initialize(pagy:)
      @pagy = pagy
    end

    def render?
      @pagy.last > 1
    end

    def call
      # series_nav builds escaped HTML from integers and pagy's own labels.
      nav = @pagy.series_nav(aria_label: t("ui.pagination.label")).html_safe # rubocop:disable Rails/OutputSafety
      tag.div(nav, class: "ui-pagination flex justify-center")
    end
  end
end
