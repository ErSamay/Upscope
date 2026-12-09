module Ui
  # Menu that opens from a trigger button. Closes on outside click and Esc.
  # `header` is optional text at the top of the menu that is not an item (spec 003: the user's email).
  # `side: :top` opens the menu above the trigger, for triggers at the bottom of the screen.
  class DropdownComponent < ViewComponent::Base
    renders_one :trigger
    renders_one :header
    renders_many :items, Ui::DropdownItemComponent

    ALIGNS = {
      left: "left-0 origin-top-left",
      right: "right-0 origin-top-right"
    }.freeze

    SIDES = {
      bottom: "top-full mt-2",
      top: "bottom-full mb-2"
    }.freeze

    def initialize(align: :right, side: :bottom)
      @align = ALIGNS.fetch(align.to_sym) { raise ArgumentError, "Unknown dropdown align: #{align}" }
      @side = SIDES.fetch(side.to_sym) { raise ArgumentError, "Unknown dropdown side: #{side}" }
    end

    private

    def trigger_classes
      Ui::ButtonComponent.classes(variant: :secondary, size: :sm)
    end
  end
end
