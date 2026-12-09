# 0002: PostgreSQL only. No Elasticsearch, no Redis

| | |
|---|---|
| **Status** | Accepted |
| **Date** | 2026-12-07 |

## Context

Upscope stores three kinds of data:

| Data | Shape | Size |
|---|---|---|
| Accounts, checks, channels, pages | Small, relational | Thousands of rows per account at most |
| Check results | Time series, append only | About 1.4 million rows a day per 1,000 checks |
| Jobs, cache, websockets | Short lived | Rails 8 keeps them in the database (Solid Queue, Cache, Cable) |

Elasticsearch was suggested for search.

## Decision

Use PostgreSQL 17 for everything. Do not add Elasticsearch or Redis in v1.

| Need | How PostgreSQL covers it |
|---|---|
| Search checks by name or URL | `ILIKE` with a `pg_trgm` GIN index. A few thousand rows per account |
| Filter by status, type, tag | Normal indexes |
| Check results over time | Monthly partitions by `checked_at`. Old months are removed as whole partitions |
| Charts over long ranges | Hourly and daily summary tables, updated on every result |
| Jobs, cache, live updates | Solid Queue, Solid Cache, Solid Cable |

## Why not Elasticsearch

- Our search is a filter over a small list per account. Elasticsearch is built for full text search over large text, which we do not have.
- It is a second store to keep in sync with PostgreSQL. Every write would go to two places.
- It is one more service to run, secure, back up and pay for.
- Time series charts are better served by summary tables than by search queries.

## When to revisit

Revisit if one of these becomes true:

- We store and search large text, such as response bodies or logs, across many accounts.
- Result writes exceed what one PostgreSQL primary can handle after partitioning and summary tables. Then look at TimescaleDB or ClickHouse for results first, not Elasticsearch.
- Search needs typo tolerance or ranking that `pg_trgm` cannot give.

## Consequences

- One database to run, back up and monitor.
- `db/structure.sql` replaces `db/schema.rb`, because `schema.rb` cannot store partitioned tables.
- Spec 033 must handle partition removal carefully. It is a destructive operation, so it is reviewed by the user.
