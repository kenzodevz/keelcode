---
name: keelcode-document
description: Update specs, architecture notes, ADRs, README, API docs and changelog so documentation matches the code. Use at the end of every standard or high-risk change, after any user-visible change, and when recording an architecture decision.
---

# Document

## Quick card

1. Spec: set `Status: Implemented`. Note any AC that changed and why.
2. Did setup, commands or env var names change? Update the README. Run every command you write.
3. Did a public API, CLI flag or route change? Update its docs.
4. Did you choose between real options (a library, a data model, a pattern)? Write an ADR with `references/adr-template.md`.
5. Does the project keep a changelog? Add one user-facing line under *Unreleased*.
6. Did facts about the project change? Update `.agents/project/profile.md`.
7. Delete comments that your change made wrong.

Done when: no doc says something the code no longer does.

The rest of this file explains each step. Read the part you need when a step is unclear.

Documentation that disagrees with the code is worse than none. Update only what the change made untrue or what a future reader would need; don't write docs for their own sake.

## Checklist

Walk each line; most changes touch two or three.

| Doc | Update when | How |
| --- | --- | --- |
| Spec (`docs/specs/<id>/spec.md`) | Always, for spec'd work | Status → `Implemented`. Record any AC that changed during the build, with the reason, in its change log. |
| Plan | Implementation diverged | Note the divergence and why in its change log. |
| ADR (`docs/adr/NNNN-<slug>.md`) | You chose between real alternatives that are costly to reverse: a dependency, a data model, a protocol, a pattern new to the codebase | Use [references/adr-template.md](references/adr-template.md). Never edit an accepted ADR's decision; supersede it with a new one. |
| Architecture overview | Modules, boundaries or data flow changed | Edit the affected section; keep diagrams as text (Mermaid) so they diff. |
| README / getting started | Setup, commands, env var names or prerequisites changed | Edit; verify any command you write by running it. |
| API docs / OpenAPI / CLI help | Public interface changed | Generate from source if the project does; otherwise edit by hand next to the code. |
| Code comments | Code's *why* isn't obvious from the code | Explain why, not what. Delete comments the change made wrong. |
| Changelog | The project keeps one | Add an entry under *Unreleased* in its existing format (often Keep a Changelog). User-facing language. |
| Profile (`.agents/project/profile.md`) | Stack, commands, conventions, or risk areas changed | Update the section and the Verified line. |
| Recipe (`.agents/recipes/verify.md`) | How to run or test changed | `keelcode-verify` owns this; make sure it happened. |

## Rules

- Follow the project's existing doc locations and formats (the profile's *Docs locations*). KeelCode paths are only the default.
- Every command and code sample in docs is one you ran.
- Docs-only changes are exempt from TDD, not from verification: render the Markdown, run the samples, check the links (`lychee`, `markdown-link-check`, or by hand if the project has nothing).

## Result

```
Docs updated: <path — what changed>
ADRs: <new ADR path and title, or none>
Checked: <how — commands run, links checked, render>
```
