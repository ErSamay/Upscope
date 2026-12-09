module Ui
  # Initials in a circle. "Samay Jain" is "SJ", "samay" is "S", blank is "?".
  class AvatarComponent < ViewComponent::Base
    SIZES = {
      sm: "size-6 text-[10px]",
      md: "size-8 text-xs",
      lg: "size-10 text-sm"
    }.freeze

    def self.initials(name)
      words = name.to_s.split
      return "?" if words.empty?

      [ words.first, (words.last if words.size > 1) ].compact.map { |word| word[0] }.join.upcase
    end

    def initialize(name:, size: :md)
      @name = name
      @size = SIZES.fetch(size.to_sym) { raise ArgumentError, "Unknown avatar size: #{size}" }
    end

    def call
      tag.span(self.class.initials(@name), "aria-hidden": "true",
        class: "inline-flex shrink-0 items-center justify-center rounded-full bg-primary/20 font-semibold text-fg #{@size}")
    end
  end
end
