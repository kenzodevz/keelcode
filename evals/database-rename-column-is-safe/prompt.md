---
description: Renaming a column in a live table routes to keelcode-database and uses expand/contract instead of a plain rename.
tags: [routing, database]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Edit, Write, Bash, TodoWrite]
---

rename the users name column to full_name, we have like 2 million users in prod already. write the migration
