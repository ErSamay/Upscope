module Charts
  # Number formatting and scaling for server-rendered charts (spec 008). Plain Ruby, no view code.
  class Scale
    STEPS = [ 1, 2, 2.5, 5, 10 ].freeze
    TICKS = 4

    attr_reader :max

    # values: the numbers to plot (nil allowed). The y axis runs from 0 to a nice max at or above the largest value.
    def initialize(values, unit: :ms)
      @unit = unit
      @max = self.class.nice_max(values.compact.max)
    end

    # 1, 2, 2.5 or 5 times a power of 10, at or above value. 1 for an empty chart.
    def self.nice_max(value)
      return 1 if value.nil? || value <= 0

      magnitude = 10**Math.log10(value).floor
      step = STEPS.find { |candidate| candidate * magnitude >= value }
      clean(step * magnitude)
    end

    def self.clean(number)
      number == number.to_i ? number.to_i : number
    end

    # Grid values from the bottom up, without 0: for max 200, [50, 100, 150, 200].
    def ticks
      (1..TICKS).map { |index| self.class.clean(max * index / TICKS.to_f) }
    end

    # Pixel y for a value: 0 at the bottom (height), max at the top (0).
    def y(value, height)
      (height - (value.to_f / max * height)).round(2)
    end

    # Pixel x for a time inside the range.
    def self.x(time, range, width)
      span = range.end - range.begin
      return 0.0 if span <= 0

      ((time - range.begin) / span * width).round(2)
    end

    # "250 ms", "1.2 s", "2 s"
    def label(value)
      raise ArgumentError, "Unknown unit: #{@unit}" unless @unit == :ms

      return "#{value.round} ms" if value < 1000

      "#{self.class.clean((value / 1000.0).round(1))} s"
    end
  end
end
