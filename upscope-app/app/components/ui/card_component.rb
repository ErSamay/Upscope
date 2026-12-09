module Ui
  # Bordered surface with an optional title, header actions and footer.
  class CardComponent < ViewComponent::Base
    renders_one :header_actions
    renders_one :footer

    def initialize(title: nil, padded: true)
      @title = title
      @padded = padded
    end

    private

    def header?
      @title.present? || header_actions?
    end

    def body_class
      @padded ? "p-5" : nil
    end
  end
end
