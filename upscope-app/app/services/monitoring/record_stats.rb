module Monitoring
  # Adds one result to the hourly and daily stats rows with SQL increments.
  # LEAST and GREATEST ignore NULL in PostgreSQL, so a failure without a response time keeps min and max.
  class RecordStats
    # Fixed SQL per table. Columns of the existing row must be qualified with the table name.
    HOURLY_INCREMENTS = Arel.sql(<<~SQL.squish).freeze
      checks_count = check_stats_hourly.checks_count + EXCLUDED.checks_count,
      failures_count = check_stats_hourly.failures_count + EXCLUDED.failures_count,
      responses_count = check_stats_hourly.responses_count + EXCLUDED.responses_count,
      response_time_sum_ms = check_stats_hourly.response_time_sum_ms + EXCLUDED.response_time_sum_ms,
      response_time_min_ms = LEAST(check_stats_hourly.response_time_min_ms, EXCLUDED.response_time_min_ms),
      response_time_max_ms = GREATEST(check_stats_hourly.response_time_max_ms, EXCLUDED.response_time_max_ms)
    SQL

    DAILY_INCREMENTS = Arel.sql(<<~SQL.squish).freeze
      checks_count = check_stats_daily.checks_count + EXCLUDED.checks_count,
      failures_count = check_stats_daily.failures_count + EXCLUDED.failures_count,
      responses_count = check_stats_daily.responses_count + EXCLUDED.responses_count,
      response_time_sum_ms = check_stats_daily.response_time_sum_ms + EXCLUDED.response_time_sum_ms,
      response_time_min_ms = LEAST(check_stats_daily.response_time_min_ms, EXCLUDED.response_time_min_ms),
      response_time_max_ms = GREATEST(check_stats_daily.response_time_max_ms, EXCLUDED.response_time_max_ms)
    SQL

    def initialize(check, outcome, checked_at)
      @check = check
      @outcome = outcome
      @checked_at = checked_at.utc
    end

    def call
      CheckStatHourly.upsert(row.merge(bucket_start: @checked_at.beginning_of_hour),
                             unique_by: :index_check_stats_hourly_on_check_id_and_bucket_start,
                             on_duplicate: HOURLY_INCREMENTS, record_timestamps: false)
      CheckStatDaily.upsert(row.merge(bucket_date: @checked_at.to_date),
                            unique_by: :index_check_stats_daily_on_check_id_and_bucket_date,
                            on_duplicate: DAILY_INCREMENTS, record_timestamps: false)
    end

    private

    def row
      time = @outcome.response_time_ms
      {
        check_id: @check.id, checks_count: 1, failures_count: @outcome.passed ? 0 : 1,
        responses_count: time ? 1 : 0, response_time_sum_ms: time || 0,
        response_time_min_ms: time, response_time_max_ms: time
      }
    end
  end
end
