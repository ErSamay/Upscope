module Monitoring
  # Makes sure monthly check_results partitions exist for this UTC month and the next months_ahead.
  # Table names and bounds come only from computed dates, never from input. Safe to run again.
  class CreateResultPartitions
    def call(months_ahead: 2)
      first_month = Time.current.utc.to_date.beginning_of_month
      (0..months_ahead).map { |offset| create_partition(first_month.next_month(offset)) }
    end

    private

    def create_partition(month)
      name = "check_results_#{month.strftime('%Y_%m')}"
      connection.execute(<<~SQL.squish)
        CREATE TABLE IF NOT EXISTS #{connection.quote_table_name(name)} PARTITION OF check_results
        FOR VALUES FROM (#{bound(month)}) TO (#{bound(month.next_month)})
      SQL
      name
    end

    def bound(date)
      connection.quote("#{date.iso8601} 00:00:00+00")
    end

    def connection
      CheckResult.connection
    end
  end
end
