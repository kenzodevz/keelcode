# Migration review

Answer each before merging a migration.

1. Does it run on an empty database **and** on a copy of production-sized data?
2. Can it be rolled back? Is the rollback tested?
3. Does any step lock a big table (adding a column with a volatile default on old Postgres/MySQL, type changes, plain index builds)? How long?
4. Does the old version of the app still work after it runs (deploys are not instant)?
5. Does it delete or overwrite data? Is there a backup and did the user approve it?
6. Are backfills batched, resumable and idempotent (safe to run twice)?
7. Are new foreign keys and filter columns indexed?
8. Does `keelcode migration-check` pass, or is each warning explained in the PR?
