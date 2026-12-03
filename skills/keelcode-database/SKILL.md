---
name: keelcode-database
description: Change databases safely: schema design, migrations, backfills, indexes, slow queries, seeds and backups, never losing data. Use when the user mentions a database, table, column, schema, migration, SQL, ORM (Prisma, Django, Rails, Laravel, TypeORM, Drizzle, SQLAlchemy), a slow query or an index, or asks to rename, drop or change data.
---

# Database

## Quick card

1. **Know the environment.** Local, staging or production? Real data is never touched without the user's explicit yes for that exact command.
2. **Read the current schema** and the migration history before changing anything. Use the project's migration tool; never edit a migration that already ran elsewhere.
3. **Write the migration and its test first** (`keelcode-tdd`): the test runs the migration on sample data and checks the result, and that it can be rolled back.
4. **Check it:** `bash .agents/scripts/keelcode migration-check`. Any destructive step (drop, truncate, delete without where, column type change, NOT NULL on existing rows) needs the safe pattern below or the user's approval.
5. **Make breaking changes in steps** (expand, migrate, contract): add new → write to both → backfill in batches → read from new → remove old in a later release.
6. **Indexes** for columns you filter, join or sort on; build them without locking (`CREATE INDEX CONCURRENTLY` in Postgres, online DDL in MySQL).
7. **Slow query?** Run `EXPLAIN` (or `EXPLAIN ANALYZE` on a copy) before and after; fix N+1 queries with joins or eager loading.
8. **Verify:** migrate up, down and up again on a fresh database, then `keelcode verify` → `RESULT: PASS`. Report the migration, the rollback, and any step that needs a backup first.

Never run on real data without approval: `migrate reset`, `db push --force-reset` or `--accept-data-loss`, `db:drop`, `migrate:fresh`, `flush`, `DROP`, `TRUNCATE`, `DELETE`/`UPDATE` without `WHERE`, `FLUSHALL`, `dropDatabase`. KeelCode's guard stops these and asks.

The rest of this file explains each step. Read the part you need when a step is unclear.

## Safe patterns

| Change | Unsafe | Safe |
| --- | --- | --- |
| Rename a column | `RENAME COLUMN` while the old code runs | Add new column → write both → backfill → switch reads → drop old later |
| Add NOT NULL | `ALTER ... SET NOT NULL` on a full table | Add nullable with default → backfill in batches → add the constraint (`NOT VALID` then `VALIDATE` in Postgres) |
| Drop a column | Drop in the same release as the code change | Stop using it in code first; drop in a later release after a backup |
| Change a type | `ALTER TYPE` on a large table | New column of the new type → backfill → switch |
| Big backfill | One `UPDATE` over millions of rows | Batches of 1,000–10,000 by primary key, with a pause, resumable |
| Add an index | Plain `CREATE INDEX` on a busy table | `CREATE INDEX CONCURRENTLY` (outside a transaction) |
| Delete data | `DELETE FROM t` | Soft delete, or `DELETE ... WHERE` with a count check and a backup |

## Schema design checklist

- Every table has a primary key; foreign keys have indexes and a clear `ON DELETE` rule.
- Money is an integer in cents or a fixed decimal, never float. Times are stored in UTC with a time zone type.
- Constraints live in the database too (unique, not null, check), not only in the app.
- Names follow the project's existing convention (singular or plural, snake_case).
- Personal data is marked; only what's needed is stored.

## Queries

- Parameters only, never string-built SQL (see `keelcode-security`).
- Select only the columns you need; paginate lists (keyset pagination for large tables).
- Look for N+1 loops: a query inside a loop over rows. Use a join, `IN (...)`, or the ORM's eager loading (`include`, `select_related`/`prefetch_related`, `includes`, `with`).
- Wrap multi-step writes in a transaction; keep transactions short.

## Backups and rollback

Before any destructive step on shared data: confirm a recent backup exists and can be restored, write the rollback steps in the PR, and run it first on staging or a copy.

## Tools by stack

| Stack | New migration | Apply | Roll back |
| --- | --- | --- | --- |
| Prisma | `prisma migrate dev --name x` | `prisma migrate deploy` | write a new down migration |
| Django | `manage.py makemigrations` | `manage.py migrate` | `manage.py migrate app <previous>` |
| Rails | `rails g migration X` | `rails db:migrate` | `rails db:rollback` |
| Laravel | `php artisan make:migration x` | `php artisan migrate` | `php artisan migrate:rollback` |
| Alembic | `alembic revision --autogenerate -m x` | `alembic upgrade head` | `alembic downgrade -1` |
| Drizzle | `drizzle-kit generate` | `drizzle-kit migrate` | write a new migration |
| Knex | `knex migrate:make x` | `knex migrate:latest` | `knex migrate:rollback` |
