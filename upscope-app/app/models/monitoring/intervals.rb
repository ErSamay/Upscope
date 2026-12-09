module Monitoring
  # Math on half-open time intervals [start, end), as two-element arrays (spec 008).
  # Used by Monitoring::UptimeCalculator. Works with Time or Numeric values.
  module Intervals
    module_function

    # The common part of two intervals, or nil when they do not overlap (touching is not overlapping).
    def overlap(first, second)
      start = [ first[0], second[0] ].max
      finish = [ first[1], second[1] ].min
      finish > start ? [ start, finish ] : nil
    end

    # Sorted list where overlapping or touching intervals are joined. Empty intervals are dropped.
    def merge(list)
      list.select { |start, finish| finish > start }.sort_by(&:first).each_with_object([]) do |(start, finish), merged|
        if merged.any? && start <= merged.last[1]
          merged.last[1] = [ merged.last[1], finish ].max
        else
          merged << [ start, finish ]
        end
      end
    end

    # Total length of the list, counting each second once.
    def total(list)
      merge(list).sum { |start, finish| finish - start }
    end
  end
end
