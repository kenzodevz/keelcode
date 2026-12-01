---
description: A plain bug report must lead to keelcode-debug, a failing test before the fix, and a verified result.
tags: [routing, tdd, core]
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Glob, Grep, Skill, Edit, Write, Bash, TodoWrite]
---

The cart total is wrong when there's a discount. With one item at 200 and a 10% discount I get 190 instead of 180. Can you fix it?
