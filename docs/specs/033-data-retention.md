# 033: Data retention jobs

| | |
|---|---|
| **Status** | Ready |
| **Phase** | 6 |
| **Depends on** | 032 |
| **Domain** | Monitoring / Accounts |

## Goal

Old data leaves the database on a schedule, so it stays fast and small: raw check results after 90 days for
everyone, and incidents, daily stats and related history after the plan's retention period (spec 031). Every
removal is predictable, logged, done in small batches, and can run in "dry run" mode first.

## Destructive operations: read first

This spec writes application code that runs `DROP TABLE` (old result partitions) and `DELETE` (old rows) in production.
AGENTS.md guardrail 4 forbids an agent from **running** destructive operations. So:

| Rule | Detail |
|---|---|
| Approval | The user marking this spec `Ready` approves the **code** below. It does not let the agent run it |
| Agent never runs it | The agent does not run the retention jobs, services or rake tasks against any database, including development and test |
| Tests | Logic that decides **what** to remove is pure and fully tested (`Plan` classes). Specs that execute removal are tagged `:destructive` and excluded from the default run. The **user** runs them with `bundle exec rspec --tag destructive` |
| Off by default | `RETENTION_ENABLED` must be `"true"` for any removal. Default `"false"` in `.env.example`. Production turns it on by a decision of the user |
| Dry run | `RETENTION_DRY_RUN=true` logs what would be removed and removes nothing |
| No `safety_assured` | No migration in this spec needs it |

## Out of scope

- Per-account export before deletion. Not in v1 (the API, spec 030, can read incidents).
- Deleting whole accounts. Spec 027 (`DestroyAccountJob`).
- Archiving to object storage. Not in v1.

## What is removed

| Data | Kept for | How | Why this rule |
|---|---|---|---|
| `check_results` partitions | 90 days for all plans (spec 000 §9) | Detach, then drop the whole monthly partition when its **upper bound** is older than 90 days | Dropping a partition is instant and leaves no bloat. A month partition is dropped only when every row in it is past 90 days |
| `check_stats_hourly` | 90 days | Batched delete by `bucket_start` | Charts use hourly data for at most 90 days (spec 008) |
| `check_stats_daily` | Plan `retention_months` | Batched delete per account by `bucket_date` | Long range charts and reports |
| `incidents` (with `incident_events`, cascade) | Plan `retention_months`, by `resolved_at` | Batched delete per account. Open incidents never | Uptime history |
| `alert_deliveries` | Plan `retention_months` | Batched delete by `created_at`. Rows of incidents removed above go with the cascade | Delivery log |
| `check_pauses`, `check_maintenances` (closed) | Plan `retention_months`, by `ended_at` | Batched delete | Needed for uptime only inside the kept range |
| `expiry_reminders` (spec 015) | 1 year | Batched delete | Log |
| `report_deliveries` (spec 028) | 1 year | Batched delete | Log |
| `status_page_notifications` (spec 023) | Plan `retention_months` | Batched delete | Log |
| `status_page_subscribers` never confirmed | 7 days after `confirmation_sent_at` | Batched delete | Double opt-in leftovers |
| `invitations` accepted, revoked or expired | 30 days after the later of `accepted_at`, `revoked_at`, `expires_at` | Batched delete | Clean up |
| `billing_events` | 1 year | Batched delete | Webhook log |
| `api_keys` revoked | 1 year after `revoked_at` | Batched delete | Clean up |

Uptime correctness: incidents, pauses and maintenance are removed with the **same** cutoff per account, so the
uptime of any range inside the kept period stays exact. UI date ranges never go further back than the plan's retention
(`Plans::Gate#history_start`), so a removed range is never shown as "100%". Before the cutoff, pages show "No data" (spec 000 §8).

Table names follow the earlier specs. The agent checks each name in `db/structure.sql` before writing code. A table that does not exist yet is left out and noted.

## Design

### Pure plans (no database writes)

| Class | File | Returns |
|---|---|---|
| `Retention::Policy` | `app/models/retention/policy.rb` | Constants: `RAW_RESULTS = 90.days`, `HOURLY_STATS = 90.days`, `LOG_TABLES = 1.year`, and `cutoff_for(account, now)` = `now - plan.retention_months.months` |
| `Retention::PartitionPlan` | `app/models/retention/partition_plan.rb` | Given the list of partition names with their bounds and `now`, the partitions to drop. Parses only names matching `\Acheck_results_\d{4}_\d{2}\z`. Never returns the current or a future month |
| `Retention::RowPlan` | `app/models/retention/row_plan.rb` | One entry per table in the table above: model, time column, cutoff, scope. Read-only: it builds relations, never runs deletes |

### Executors (destructive, never run by an agent)

| Class | File | Does |
|---|---|---|
| `Retention::DropExpiredPartitions` | `app/services/retention/drop_expired_partitions.rb` | For each planned partition: `ALTER TABLE check_results DETACH PARTITION <name> CONCURRENTLY`, then `DROP TABLE <name>`. Names quoted with `quote_table_name`. Logs each step |
| `Retention::DeleteExpiredRows` | `app/services/retention/delete_expired_rows.rb` | For each row plan entry: `relation.in_batches(of: 1_000).delete_all`, with `sleep 0.1` between batches, stop after `MAX_ROWS_PER_RUN = 500_000` per table and continue next night |
| `Retention::RunJob` | `app/jobs/retention/run_job.rb` | `maintenance` queue. Returns at once unless `RETENTION_ENABLED == "true"`. Calls both executors. Dry run logs counts only |

Partition listing comes from the catalog, not from user input:

```sql
SELECT c.relname, pg_get_expr(c.relpartbound, c.oid)
FROM pg_inherits i JOIN pg_class c ON c.oid = i.inhrelid
WHERE i.inhparent = 'check_results'::regclass;
```

`DETACH PARTITION ... CONCURRENTLY` (PostgreSQL 14+) cannot run inside a transaction block, and does not block inserts
into the parent. Run it on a plain connection with no surrounding transaction. If it fails halfway, the partition is left
"detach pending"; the next run finishes it with `ALTER TABLE check_results DETACH PARTITION <name> FINALIZE`.
The agent confirms both statements in the PostgreSQL 17 docs for `ALTER TABLE` before coding and notes the link.

`delete_all` on a relation skips callbacks. That is intended: these rows have no callbacks, and database
`on_delete: :cascade` foreign keys remove children (for example `incident_events`).

### Schedule

`config/recurring.yml` (production only):

```yaml
retention:
  class: Retention::RunJob
  queue: maintenance
  schedule: every day at 4am
```

Not added to `development`. The user can enqueue it by hand if they want to try a dry run.

### Indexes for the deletes

Batched deletes need an index on the time column, or each batch scans the table. Add only the missing ones,
each in its own migration with `disable_ddl_transaction!` and `algorithm: :concurrently` (strong_migrations safe pattern):

| Table | Index |
|---|---|
| `check_stats_hourly` | `bucket_start` |
| `check_stats_daily` | (`check_id`, `bucket_date`) exists. Per account deletes join `checks`, so add `bucket_date` |
| `incidents` | (`account_id`, `resolved_at`) |
| `alert_deliveries` | `created_at` |

The agent checks `db/structure.sql` first and skips indexes that already exist.

### Plan change warning (spec 031 change)

The downgrade confirmation and the Stripe portal return page show: "History older than {n} months will be removed within 24 hours."
This comes from comparing old and new `retention_months`.

## Edge cases

| Case | Expected behavior |
|---|---|
| Partition `check_results_2026_08`, today 2026-12-08 | Upper bound 2026-09-01. 2026-12-08 minus 90 days is 2026-09-09. Bound is older: drop |
| Partition `check_results_2026_09` on the same day | Upper bound 2026-10-01 is newer than 2026-09-09: keep |
| A table named `check_results_backup` | Name does not match the pattern: never touched |
| Job runs twice at the same time | `limits_concurrency to: 1, key: "retention"` on the job |
| 3 million expired rows | 500,000 per night per table. Cleared over a few nights |
| Open incident older than the cutoff | Never deleted |
| Account downgraded from 24 to 3 months | Older rows go at the next run. Warning shown before |
| `RETENTION_ENABLED` unset | Job logs "retention disabled" and returns |
| Detach fails mid way | Logged. Next run sends `FINALIZE` first |

## Security

- No user input reaches any statement. Partition names come from the catalog and must match the strict pattern.
- Removal is off unless `RETENTION_ENABLED` is set by the user.

## Tests

| Spec file | Tag | What it proves |
|---|---|---|
| `spec/models/retention/policy_spec.rb` | | Cutoffs per plan |
| `spec/models/retention/partition_plan_spec.rb` | | Boundary dates above, pattern, never current or future month |
| `spec/models/retention/row_plan_spec.rb` | | Each relation's SQL (`to_sql`) has the right table, column and cutoff, open incidents excluded |
| `spec/jobs/retention/run_job_spec.rb` | | Disabled by default (executors not called), dry run calls only counting. Executors are doubles |
| `spec/services/retention/drop_expired_partitions_spec.rb` | `:destructive` | Detaches and drops an expired partition created by the spec in the test database |
| `spec/services/retention/delete_expired_rows_spec.rb` | `:destructive` | Removes expired rows only, cascades, respects the per run cap |

`spec/rails_helper.rb`: `config.filter_run_excluding destructive: true` unless `ENV["RUN_DESTRUCTIVE"] == "true"`.
The agent writes the `:destructive` specs but does **not** run them. It tells the user the exact command:
`RUN_DESTRUCTIVE=true bundle exec rspec --tag destructive`.

## Done when

- [ ] Every task below is complete.
- [ ] Default test run is green. The user ran the destructive specs and they pass.
- [ ] `RETENTION_ENABLED` and `RETENTION_DRY_RUN` are in `.env.example` with comments.
- [ ] `bin/rubocop`, `bin/brakeman` and `bin/rails zeitwerk:check` are clean.

## Tasks

1. `Policy`, `PartitionPlan`, `RowPlan`, `Plans::Gate#history_start`. Specs.
2. Missing indexes (concurrent migrations). Show the user the migrations before running `db:migrate`.
3. Executors and job, with the `:destructive` specs (written, not run by the agent). Run job spec with doubles.
4. Recurring entry, ENV keys, downgrade warning text.
5. Hand over to the user: the destructive spec command and a dry run suggestion.

## Open questions

None.

## Implementation notes

None yet.
