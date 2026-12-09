module Ui
  # Centered message for an empty list, inside a card.
  class EmptyStateComponent < ViewComponent::Base
    renders_one :actions

    def initialize(title:, body: nil, icon: nil)
      @title = title
      @body = body
      @icon = icon
    end
  end
end
