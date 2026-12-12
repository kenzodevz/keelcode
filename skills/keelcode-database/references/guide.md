# Database: details

The reasons and examples behind each step of the `keelcode-database` quick card. Read only the part you need.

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
