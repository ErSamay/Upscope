module Incidents
  # Seconds as short text: "45s", "12m", "2h 13m", "3d 4h". The two largest units, without zeros.
  module DurationLabel
    UNITS = [ [ "d", 86_400 ], [ "h", 3600 ], [ "m", 60 ], [ "s", 1 ] ].freeze

    def self.call(seconds)
      seconds = seconds.to_i.clamp(0..)
      return "0s" if seconds.zero?

      index = UNITS.index { |_unit, size| seconds >= size }
      major_unit, major_size = UNITS[index]
      parts = [ "#{seconds / major_size}#{major_unit}" ]

      minor_unit, minor_size = UNITS[index + 1]
      minor = minor_size && (seconds % major_size) / minor_size
      parts << "#{minor}#{minor_unit}" if minor&.positive?
      parts.join(" ")
    end
  end
end
