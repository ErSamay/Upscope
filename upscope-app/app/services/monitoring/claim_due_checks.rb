module Monitoring
  # Claims due checks in one statement and moves their next_check_at, so two schedulers never
  # run the same check (spec 000 section 7.2). Returns the claimed ids.
  # MATERIALIZED makes PostgreSQL run the locking subquery exactly once. With a plain `IN (SELECT ... LIMIT)`
  # the planner may run it more than once, and with SKIP LOCKED each run can return other rows, so more than
  # the limit got claimed (seen in spec 009).
  class ClaimDueChecks
    SQL = <<~SQL.squish
      WITH due AS MATERIALIZED (
        SELECT id FROM checks
        WHERE status NOT IN ('paused', 'maintenance')
          AND next_check_at <= now()
        ORDER BY next_check_at
        LIMIT ?
        FOR UPDATE SKIP LOCKED
      )
      UPDATE checks
      SET next_check_at = now() + make_interval(secs => checks.interval_seconds)
      FROM due
      WHERE checks.id = due.id
      RETURNING checks.id
    SQL

    def call(limit: 1000)
      Check.connection.select_values(Check.sanitize_sql_array([ SQL, Integer(limit) ]))
    end
  end
end
