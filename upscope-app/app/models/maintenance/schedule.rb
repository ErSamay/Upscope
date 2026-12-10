module Maintenance
  # When a maintenance window runs (spec 024). Pure: no queries. All math is in the window's time zone, so
  # "02:00" stays 02:00 local across DST. A start inside a spring-forward gap moves to the first valid time after it;
  # an ambiguous fall-back time takes its first occurrence (ActiveSupport's TimeZone#local).
  #
  #   schedule = Maintenance::Schedule.new(window)
  #   schedule.occurrence_at(Time.current)              # Range of the occurrence covering the time, or nil
  #   schedule.next_occurrences(from: Time.current, count: 3)
  class Schedule
    # How far ahead next_occurrences looks. Every kind with a valid setup runs at least once a month.
    HORIZON_DAYS = 800

    def initialize(window)
      @window = window
      @zone = window.zone
      @duration = window.duration_minutes.to_i.minutes
    end

    def occurrence_at(time)
      return nil unless runnable?

      first_day = (time - @duration).in_time_zone(@zone).to_date
      last_day = time.in_time_zone(@zone).to_date
      last_day.downto(first_day).each do |date|
        next unless qualifies?(date)

        range = range_for(date)
        return range if range.cover?(time)
      end
      nil
    end

    # Occurrences that have not ended by `from`, the running one first. `starting_before:` stops at later ones.
    def next_occurrences(from:, count:, starting_before: nil)
      return [] unless runnable?

      limit = starting_before
      date = (from - @duration).in_time_zone(@zone).to_date
      last = [ date + HORIZON_DAYS, @window.ends_on, (@window.starts_on if @window.once?) ].compact.min
      found = []
      while date <= last && found.size < count
        if qualifies?(date)
          range = range_for(date)
          break if limit && range.begin > limit

          found << range if range.end > from
        end
        date += 1
      end
      found
    end

    private

    def runnable?
      @window.starts_on.present? && @window.start_time.present? && @duration.positive?
    end

    def qualifies?(date)
      return false if date < @window.starts_on
      return false if @window.ends_on && date > @window.ends_on

      case @window.kind
      when "once" then date == @window.starts_on
      when "daily" then true
      when "weekly" then @window.weekdays.include?(date.wday)
      when "monthly" then date.day == [ @window.day_of_month.to_i, date.end_of_month.day ].min
      else false
      end
    end

    def range_for(date)
      start = @zone.local(date.year, date.month, date.day, @window.start_time.hour, @window.start_time.min)
      start...(start + @duration)
    end
  end
end
