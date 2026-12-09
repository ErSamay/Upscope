# Partitioned by month on checked_at (spec 000 section 9, spec 005).
# safety_assured: approved by the user for this one migration through spec 005. It creates new tables only.
class CreateCheckResults < ActiveRecord::Migration[8.1]
  def up
    safety_assured do
      execute <<~SQL
        CREATE TABLE check_results (
          id bigserial NOT NULL,
          checked_at timestamptz NOT NULL,
          check_id bigint NOT NULL,
          passed boolean NOT NULL,
          response_time_ms integer,
          status_code integer,
          error_code character varying,
          error_message character varying,
          details jsonb NOT NULL DEFAULT '{}'::jsonb,
          PRIMARY KEY (id, checked_at)
        ) PARTITION BY RANGE (checked_at);

        CREATE INDEX index_check_results_on_check_id_and_checked_at
          ON check_results (check_id, checked_at DESC);
      SQL

      # Current UTC month and the next 2. Names and bounds come from computed dates only.
      first_month = Time.now.utc.to_date.beginning_of_month
      3.times do |offset|
        from = first_month.next_month(offset)
        execute <<~SQL
          CREATE TABLE IF NOT EXISTS check_results_#{from.strftime('%Y_%m')} PARTITION OF check_results
            FOR VALUES FROM ('#{from.iso8601} 00:00:00+00') TO ('#{from.next_month.iso8601} 00:00:00+00');
        SQL
      end
    end
  end

  def down
    safety_assured { execute "DROP TABLE check_results" }
  end
end
