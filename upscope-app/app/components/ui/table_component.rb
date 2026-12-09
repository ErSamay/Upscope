module Ui
  # A table inside a card. Pass column headers, then either:
  # - add rows with `with_row`, each holding <td> cells, or
  # - pass block content with whole <tr> rows (for rows with their own id, replaced by Turbo Streams).
  # Use Ui::TableComponent::CELL as the class of each <td>.
  class TableComponent < ViewComponent::Base
    CELL = "px-5 py-3 align-middle text-sm text-fg"
    HEADER_CELL = "px-5 py-2.5 text-left text-xs font-medium uppercase tracking-wide text-fg-muted"

    renders_many :rows

    def initialize(columns:)
      @columns = columns
    end
  end
end
