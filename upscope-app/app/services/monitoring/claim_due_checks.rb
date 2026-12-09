module Monitoring
  # Claims due checks in one statement and moves their next_check_at, so two schedulers never
  # run the same check (spec 000 section 7.2). Returns the claimed ids.
  class ClaimDueChecks
    SQL = <<~SQL.squish
      UPDATE checks
      SET next_check_at = now() + make_interval(secs => interval_seconds)
      WHERE id IN (
        SELECT id FROM checks
        WHERE status NOT IN ('paused', 'maintenance')
          AND next_check_at <= now()
        ORDER BY next_check_at
        LIMIT ?
        FOR UPDATE SKIP LOCKED
      )
      RETURNING id
    SQL

    def call(limit: 1000)
      Check.connection.select_values(Check.sanitize_sql_array([ SQL, Integer(limit) ]))
    end
  end
end
