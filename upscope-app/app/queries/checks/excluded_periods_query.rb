module Checks
  # Time that does not count toward uptime, for many checks in one query (specs 009 and 024):
  # paused periods and maintenance periods that overlap the range. Open periods have a nil ended_at.
  #
  #   Checks::ExcludedPeriodsQuery.new([ 1, 2 ], 1.day.ago...Time.current).call
  #   # => { 1 => [ #<data Period check_id: 1, started_at: ..., ended_at: nil> ] }
  class ExcludedPeriodsQuery
    Period = Data.define(:check_id, :started_at, :ended_at)

    def initialize(check_ids, range)
      @check_ids = check_ids
      @range = range
    end

    def call
      return {} if @check_ids.empty?

      sql = [ CheckPause, CheckMaintenance ].map do |model|
        model.where(check_id: @check_ids).overlapping(@range).select(:check_id, :started_at, :ended_at).to_sql
      end.join(" UNION ALL ")
      # cast_values uses the column types PostgreSQL reports, so times come back as UTC Times.
      rows = ActiveRecord::Base.connection.select_all(sql, "Checks::ExcludedPeriodsQuery").cast_values
      rows.map { |check_id, started, ended| Period.new(check_id, started, ended) }.group_by(&:check_id)
    end
  end
end
