# Audit of the original "factory" skills

> Note (v3.1): `keelcode-discover`, `-harden`, `-spike`, `-lean` and `-document` were later merged into `keelcode-setup`, `-review`, `-plan` and `-workflow` (as reference files) to save tokens. Names below are as they were at the time of the audit.

Audited 14 uploaded files on 2026-12-01 before any redesign.

## 1. Inventory

| File | What it is | Verdict |
| --- | --- | --- |
| `factory-spike/SKILL.md` (×2, byte-identical) | Throwaway proof of one risky assumption | **Keep almost verbatim** → `keelcode-spike` |
| `factory-tdd/SKILL.md` (×2, byte-identical) | Red-Green-Refactor | **Keep the rules, rewrite the text** → `keelcode-tdd` (fully rewritten in v2.3) |
| `writing-good-tests.md` (×2, byte-identical) | Test-quality rules: name the break, real over mock, mutation check | **Keep the rules, rewrite the text** → `keelcode-tdd/references/` (v2.3) |
| `factory-test-env/SKILL.md` (×2, byte-identical) | Isolated test environment + per-project recipe | **Keep core, de-platform** → `keelcode-verify` |
| `building.md` | Kanban-column orchestrator: triage → spike → plan → build → check | **Extract the method** → `keelcode-workflow`, `keelcode-plan` |
| `review.md` | Cold multi-lens review, lead verifies, max rounds | **Extract the method** → `keelcode-review` |
| `ready.md`, `merging.md` | Open PR / merge queue handling | **Merge into one** → `keelcode-ship`, later folded into `keelcode-git` (v2.6) |
| `LICENSE` (×2, byte-identical) | Licence for the original TDD text | Not needed after the v2.3 rewrite |

Five of the fourteen files were exact duplicates (verified with `cmp`). Nothing was lost by keeping one copy.

## 2. Strengths worth preserving

These are the parts that make the original system good. All of them survive in the new one, mostly in their original words.

1. **Evidence over claims.** Every result pastes the real command and output; "failures are never trimmed". This is the single most valuable rule and is now a core principle in `AGENTS.md`.
2. **Watch the test fail.** The Iron Law, the rationalization table, the red-flag list and the "stub that returns the wrong answer" trick for new functions.
3. **Test-quality rules** (`writing-good-tests.md`): name the break, hand-derived literals, no change detectors, no mock assertions, the mutation check. Kept as rules, rewritten in new words (v2.3).
4. **Spike discipline**: one question, pass condition, "fail means", prior-art check first, scratch folder outside the repo, 30-minute box, spike code never enters the build.
5. **Cold review**: reviewers get the ticket, not the builder's story. Multiple lenses in parallel, a lead that verifies each blocking finding, and a hard cap on rounds.
6. **Isolation rules**: fresh clone, scratch dir, own port, never kill a process you didn't start, secrets only through a secret manager, shared backends declared and their writing commands marked off limits.
7. **Honest reporting**: pre-existing failures named and separated from new ones; "Not covered" is a first-class result, not a hidden gap; never skip/`.only`/weaken a test to get green.
8. **Ask only when truly blocked**, and log every other decision as an Assumption.
9. **Recipes that get fixed when they break** — the seed of a self-improving system.

## 3. Weaknesses and compatibility issues

### 3.1 Platform coupling (blocks universal use)

| Coupling | Where | Fix |
| --- | --- | --- |
| Claude-Code-only tool names: `Agent`, `subagent_type`, `run_in_background`, `AskUserQuestion`, "never pass `model`" | building, review, ready, merging | Replaced by capability language: "if your agent can spawn sub-agents…, otherwise…" |
| Proprietary board API: `card_move`, `card_set_base`, `Run again: yes`, `Review rounds`, columns `todo/qa/merged/inMain` | building, review, merging, ready | Replaced by a tool-agnostic state model (spec/plan files + status field). Board integration becomes optional. |
| T3 remote environment API: `t3_environment_links`, `delegate_task`, `t3_thread_wait`, Windows PC, `claude-haiku-5-5` model | building (Windows check) | Generalised to "cross-platform verification": CI matrix first, remote runner if available, else `Not covered`. |
| Named sub-agents that don't exist elsewhere: `triage`, `builder`, `plan-writer`, `plan-reviewer`, `correctness`, `edge-cases-security`, `complexity`, `tester`, `review-lead`, `qa-env`, `shipper` | building, review | Become **roles** described inside skills. Claude adapter ships optional sub-agent files for the review lenses. |
| Vendor/stack specifics: `vault write-env`, `npx convex dev`, `convex deploy`, Next.js/Electron recipes, `<factory-folder>`, `<ui-test-kit-folder>`, `cursor.cjs`, `~/factory-qa/...stop.sh` | spike, test-env, building | Generalised: "the project's secret manager", "commands that write to shared or production systems", recipe stored in the repo. Examples kept as examples. |
| Hard-coded forbidden ports (3000, 3100, 4173, 5733, 8080) | test-env | Rule kept ("never the project's usual dev/QA ports; pick a fixed free port and record it"); the list becomes a per-project value in the profile. |
| Mac-only assumption ("your builders run on the Mac") | building | Removed. |

### 3.2 Missing capabilities (gaps against the requested lifecycle)

| Lifecycle phase | Original coverage | Gap |
| --- | --- | --- |
| **Discover** | Partial (spike step 1 "prior art"; test-env step "learn how it runs") | No project-understanding step: no profile of stack, architecture, conventions, commands, risk areas. Every agent re-learns the repo each time. → **`keelcode-discover`** |
| **Specify (SDD)** | None. Triage "Steps" and "Why" are referenced but never defined. | No requirements, acceptance criteria, non-goals, or spec lifecycle. → **`keelcode-specify`** |
| **Plan** | A `plan-writer`/`plan-reviewer` are named, but no plan format exists. "Done-when checks" appear only in review.md. | → **`keelcode-plan`** with task breakdown, Done-when, and the review/cut pass |
| **Test (TDD)** | Strong | Fine. Minor fixes only. |
| **Debug** | One paragraph ("write failing test reproducing it") | No method for diagnosis. → **`keelcode-debug`** |
| **Verify** | Strong for UI/test env | No general verification ladder (lint/format/type/build/security scan), no definition of done. → **`keelcode-verify`** |
| **Optimize** | None | Security, performance, accessibility, reliability not checked anywhere except one review lens name. → **`keelcode-harden`** |
| **Document** | None | Specs, architecture docs, ADRs, changelog never updated. → **`keelcode-document`** |
| **Self-improvement** | Recipe repair only | No lessons log, no retro, no way to improve the skills themselves. → **`keelcode-improve`** |
| **Task sizing** | None — every ticket ran the full pipeline or only the steps triage chose by an unwritten rule | → Size classes in `AGENTS.md` (trivial / small / standard / high-risk) decide which phases run. |

### 3.3 Defects and inconsistencies inside the files

1. **Broken Markdown in `factory-tdd`**: the "Good" example's code fence closes with four backticks on line 95 and the "Bad" example opens inside it, so the two examples render as one garbled block. Indentation of the test body is also lost. Fixed.
2. **Contradiction in `factory-tdd`**: "tests cover only the behaviour you change" (intro, rationalization table) vs. checklist item "Edge cases and errors covered" with no scope. Clarified: edge cases *of the behaviour you change*.
3. **Contradiction in `factory-tdd`**: the "Bug Fix" example verifies RED with `npm test`, while the RED section says a fixed `npm test` glob may ignore the file and to run just that file. Example corrected.
4. **Dangling references**: `triage`'s "Steps"/"Why", "the plan's Done-when checks", `<factory-folder>`, "the base branch you were given" — formats never defined. All now defined in `keelcode-specify` / `keelcode-plan`.
5. **`review.md` round counting is off-by-one-prone** ("Below 2 … 2 or more: this is the third failed round"). Restated as "maximum 3 review rounds".
6. **`ready.md` and `merging.md` overlap** (both can open PRs) with subtly different rules. Merged into one shipping skill with explicit approval gates, now the *Shipping jobs* section of `keelcode-git`.
7. **Secrets rule says "Never read `.env` files"** but projects without a secret manager have nothing else. Kept the strict default and added a fallback: use `.env.example` names, ask the human to supply values, never print or commit them.
8. **Skill descriptions** lacked trigger words some agents use for implicit matching (Codex/Gemini front-load the description). Rewritten to start with the use case.

### 3.4 Redundancy

- The "never pass `model`, never fork, run in foreground" boilerplate repeats in four files → stated once in `keelcode-workflow` as a delegation rule.
- "To stop, end your turn without `card_move`; your last message says what failed" repeats in three files → one "Stopping" rule in `AGENTS.md`.
- Spike and TDD each restate "spike code is thrown away" → kept in both (it is load-bearing in both directions), no other duplication.

## 4. Redesign decisions

1. **One source of truth**: `AGENTS.md` (always loaded, short) + `.agents/skills/` (loaded on demand). Both are open conventions read natively by Codex and Gemini CLI; Claude Code gets a one-line `@AGENTS.md` import and skill symlinks.
2. **Progressive disclosure**: `AGENTS.md` stays under ~150 lines. Templates, checklists and long rules live in each skill's `references/`.
3. **Project memory in the repo**: discovery output, verification recipes and lessons live in `.agents/project/`, versioned with the code, so every agent and every human sees the same facts.
4. **Specs are product artifacts, not agent artifacts**: they live in `docs/specs/` where humans review them.
5. **Capability-conditional instructions**: every place that used a vendor tool now says what to do with and without that capability (sub-agents, ask-the-user tool, browser automation, remote runners).
6. **Nothing valuable rewritten for its own sake**: spike and isolation text is kept in its original wording wherever it was already tool-neutral. The TDD and test-quality rules were kept and later rewritten in new words (v2.3).
