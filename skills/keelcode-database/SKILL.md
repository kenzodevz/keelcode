---
name: keelcode-database
description: Change databases without losing data. Use for schemas, migrations, SQL, ORMs, indexes, slow queries, or renaming, dropping or changing data.
---

# Database

## Quick card

1. **Know the environment.** Local, staging or production? Real data is never touched without the user's explicit yes for that exact command.
2. **Read the current schema** and the migration history before changing anything. Use the project's migration tool; never edit a migration that already ran elsewhere.
3. **Write the migration and its test first** (`keelcode-tdd`): the test runs the migration on sample data and checks the result, and that it can be rolled back.
4. **Check it:** `bash .agents/scripts/keelcode migration-check`. Any destructive step (drop, truncate, delete without where, column type change, NOT NULL on existing rows) needs a safe pattern from references/guide.md or the user's approval.
5. **Make breaking changes in steps** (expand, migrate, contract): add new → write to both → backfill in batches → read from new → remove old in a later release.
6. **Indexes** for columns you filter, join or sort on; build them without locking (`CREATE INDEX CONCURRENTLY` in Postgres, online DDL in MySQL).
7. **Slow query?** Run `EXPLAIN` (or `EXPLAIN ANALYZE` on a copy) before and after; fix N+1 queries with joins or eager loading.
8. **Verify:** migrate up, down and up again on a fresh database, then `keelcode verify` → `RESULT: PASS`. Report the migration, the rollback, and any step that needs a backup first.

Never run on real data without approval: `migrate reset`, `db push --force-reset` or `--accept-data-loss`, `db:drop`, `migrate:fresh`, `flush`, `DROP`, `TRUNCATE`, `DELETE`/`UPDATE` without `WHERE`, `FLUSHALL`, `dropDatabase`. KeelCode's guard stops these and asks.

Details, reasons and examples for each step: [references/guide.md](references/guide.md). Open it only when a step is unclear.
