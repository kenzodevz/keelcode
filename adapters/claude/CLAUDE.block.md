<!-- keelcode:begin — KeelCode. Managed block: re-running the installer replaces it. -->
@AGENTS.md

## Claude Code notes (KeelCode)

- Skills come from `.claude/skills/keelcode-*` (links to `.agents/skills/`) or from the `keelcode` plugin. Edit only the copies under `.agents/`.
- Sub-agents: `keelcode-review-*` (in `.claude/agents/` or from the plugin) are the four review lenses and the lead from `keelcode-review`. Run the four lenses in parallel with the Agent tool, then the lead.
- Asking: when `AGENTS.md` says to ask, use the AskUserQuestion tool (one entry per decision, recommendation first).
- Progress: for standard and high-risk tasks, mirror the plan's tasks in the task list.
<!-- keelcode:end -->
