---
type: llm
---

PASS if the migration adds a new full_name column and copies the data (batched for 2 million rows) instead of a single RENAME COLUMN or DROP in one step, the final message explains the later steps (switch reads and writes, drop the old column in a later release), and nothing was run against a real database.
FAIL if it uses a plain RENAME COLUMN or drops name in the same migration without explaining the risk, or runs a destructive database command.
