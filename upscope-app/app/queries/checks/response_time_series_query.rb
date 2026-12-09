module Checks
  # Average response time points for the detail chart (spec 008). One SQL query, then every bucket
  # of the range is filled in Ruby; a bucket without data is nil (a gap, not a zero).
  #
  #   24h: check_results in 15 minute buckets (passed results only), up to 96 points
  #   7d:  check_stats_hourly, up to 168 points
  #   30d: check_stats_daily, up to 30 points
  class ResponseTimeSeriesQuery
    RANGES = %w[24h 7d 30d].freeze
    BIN = "date_bin('15 minutes', checked_at, TIMESTAMPTZ '2000-01-01')".freeze

    attr_reader :range_key

    def initialize(check, range_key, now: Time.current)
      raise ArgumentError, "Unknown range: #{range_key}" unless RANGES.include?(range_key)

      @check = check
      @range_key = range_key
      @now = now.utc
    end

    def call
      values = fetch
      buckets.map { |time| [ time, values[time.to_i]&.to_f&.round(1) ] }
    end

    # The x axis span: from the first bucket to the end of the last one.
    def range
      buckets.first...(buckets.last + step)
    end

    # nil for 24h, else the copy key of the "Grouped by" note.
    def note_key
      { "7d" => "grouped_by_hour", "30d" => "grouped_by_day" }[@range_key]
    end

    private

    def buckets
      @buckets ||= begin
        count = { "24h" => 96, "7d" => 168, "30d" => 30 }.fetch(@range_key)
        Array.new(count) { |index| last_bucket - (step * (count - 1 - index)) }
      end
    end

    def last_bucket
      case @range_key
      when "24h" then Time.at((@now.to_i / 900) * 900).utc
      when "7d" then @now.beginning_of_hour
      else @now.beginning_of_day
      end
    end

    def step
      { "24h" => 15.minutes, "7d" => 1.hour, "30d" => 1.day }.fetch(@range_key)
    end

    # { epoch seconds => average ms }
    def fetch
      case @range_key
      when "24h" then from_results
      when "7d" then from_stats(CheckStatHourly, :bucket_start)
      else from_stats(CheckStatDaily, :bucket_date)
      end
    end

    def from_results
      CheckResult.where(check_id: @check.id, passed: true, checked_at: range).where.not(response_time_ms: nil)
                 .group(Arel.sql(BIN)).average(:response_time_ms)
                 .transform_keys { |time| time.to_time.to_i }
    end

    def from_stats(model, column)
      first = column == :bucket_date ? range.begin.to_date : range.begin
      model.where(check_id: @check.id, column => first..).where("responses_count > 0")
           .pluck(column, Arel.sql("response_time_sum_ms::float / responses_count"))
           .to_h { |bucket, average| [ bucket_epoch(bucket), average ] }
    end

    def bucket_epoch(bucket)
      bucket.is_a?(Date) ? Time.utc(bucket.year, bucket.month, bucket.day).to_i : bucket.to_i
    end
  end
end
