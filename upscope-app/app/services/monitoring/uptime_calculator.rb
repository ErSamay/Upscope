module Monitoring
  # The only place where uptime is computed (spec 000 section 8, spec 008).
  # Downtime is the time covered by incidents. Ranges are clipped to the check's life: from created_at to now.
  # Paused time (spec 009) and maintenance (spec 024) are not monitored time. Pass incidents: and excluded: to skip
  # the queries (BulkUptime).
  #
  #   calc = Monitoring::UptimeCalculator.new(check, now: Time.current)
  #   calc.percent(1.day.ago...Time.current)  # Float 0..100, or nil
  #   calc.percents([ range_a, range_b ])     # one incident query for all ranges
  class UptimeCalculator
    def initialize(check, now: Time.current, incidents: nil, excluded: nil)
      @check = check
      @now = now
      @loaded_range = nil
      @preloaded = !incidents.nil? || !excluded.nil?
      @incidents = incidents || []
      @excluded = excluded || []
    end

    def percent(range)
      percents([ range ]).first
    end

    def percents(ranges)
      load_incidents(ranges)
      ranges.map { |range| percent_for(range) }
    end

    def downtime_seconds(range)
      load_incidents([ range ])
      window = clip(range)
      window ? downtime_in(window, exclusions(*window)).round : 0
    end

    # Seconds of the range that were monitored: inside the check's life and not excluded. 0 when none.
    def monitored_seconds(range)
      load_incidents([ range ])
      window = clip(range)
      window ? [ (window[1] - window[0]) - Intervals.total(exclusions(*window)), 0 ].max : 0
    end

    # Incidents that overlap the range, up to now. Uses the incidents already loaded.
    def incidents_count(range)
      load_incidents([ range ])
      window = [ range.begin, [ range.end, @now ].min ]
      @incidents.count { |incident| Intervals.overlap(incident_interval(incident), window) }
    end

    private

    def percent_for(range)
      window = clip(range)
      return nil if window.nil?

      excluded = exclusions(*window)
      monitored = (window[1] - window[0]) - Intervals.total(excluded)
      return nil if monitored <= 0

      (monitored - downtime_in(window, excluded)) / monitored * 100
    end

    # Downtime inside the window that is not also excluded time.
    def downtime_in(window, excluded)
      down = @incidents.filter_map { |incident| Intervals.overlap(incident_interval(incident), window) }
      Intervals.total(down + excluded) - Intervals.total(excluded)
    end

    def clip(range)
      start = [ range.begin, @check.created_at ].max
      finish = [ range.end, @now ].min
      finish > start ? [ start, finish ] : nil
    end

    def incident_interval(incident)
      [ incident.started_at, incident.resolved_at || @now ]
    end

    # Time that does not count as monitored, as a list of intervals: paused time (spec 009) and maintenance (spec 024).
    def exclusions(start, finish)
      @excluded.filter_map { |period| Intervals.overlap([ period.started_at, period.ended_at || @now ], [ start, finish ]) }
    end

    # One query each for incidents and excluded periods, for the widest range asked so far. Asking for a wider range
    # later loads again. Preloaded lists (BulkUptime) are used as they are.
    def load_incidents(ranges)
      return if @preloaded

      start = ranges.map(&:begin).min
      finish = [ ranges.map(&:end).max, @now ].min
      return if @loaded_range && @loaded_range.begin <= start && @loaded_range.end >= finish

      @loaded_range = [ start, @loaded_range&.begin ].compact.min...[ finish, @loaded_range&.end ].compact.max
      @incidents = @check.incidents.overlapping(@loaded_range).to_a
      @excluded = Checks::ExcludedPeriodsQuery.new([ @check.id ], @loaded_range).call.fetch(@check.id, [])
    end
  end
end
