---
name: keelcode-ship
description: Open a pull request, merge an approved change, or handle merge conflicts, with explicit human approval gates. Use only when the user or the project's process asks for a PR, merge, or release step.
---

# Ship

## Quick card

Do ONLY the job you were asked for. Never move on to the next job by yourself. Branch, commit, sync and conflict rules come from `keelcode-git`.

**Open a PR**
1. Check that verify passed and review said Approved, on the latest commit.
2. Title: copy the style of recent PRs.
3. Body: summary, spec link, the `keelcode verify` result, Not covered, Assumptions.
4. Open it (`gh pr create` or the platform's tool). Report `Opened: <URL>`. Stop.

**Merge**: only if a human asked for it. Checks must be green and approvals present. Report `Merged: <commit>`.

**Conflict**: fix only mechanical ones (imports, lock files, separate lines). If both sides changed the same behaviour, report `Conflict:` with both sides and wait for a human.

Never: force-push, bypass protection, or merge without approval.

The rest of this file explains each step. Read the part you need when a step is unclear.

Shipping makes work visible to others or permanent. Every step here is gated: do only the job you were asked for, and never take the next one on your own.

## Jobs

| Job | Precondition | Never |
| --- | --- | --- |
| **Open** | Verified (`keelcode-verify` passed) and, for standard/high-risk work, review Approved. | Merge in the same step. |
| **Merge** | A human asked to merge *this* change, or the project's automation (merge queue) invoked you. The PR has the approvals and green checks the repo requires. | Bypass branch protection, required reviews, or failing checks. |
| **Resolve conflict** | Merge or rebase hit conflicts. | Push a resolution that changes behaviour without human approval. |

## Open

1. Confirm the branch is pushed and its tip is the commit that was verified and reviewed. If not, re-verify first.
2. Title: the project's convention (see recent PRs or `git log`), else `<type>: <summary>` (Conventional Commits).
3. Body:
   - Summary: 2–4 plain sentences, what and why.
   - Spec link and the ACs covered.
   - How it was verified: the check results (counts) and evidence paths.
   - Not covered, Assumptions, Follow-ups.
   - Last review verdict.
   - Any attribution or template the project requires (`.github/pull_request_template.md`).
4. Open it with the tool the environment has (`gh pr create`, `glab mr create`, the platform's API or MCP tool). No tool? Output the title and body for a human, plus the compare URL.
5. Report `Opened: <URL>`. Stop. Moving to merge is a human's action.

## Merge

1. Re-read the PR state: approvals, required checks, mergeability, and whether the base moved.
2. Base moved since verification? Update the branch the way the project does (merge or rebase — follow its history), re-run verification, then continue.
3. Merge with the repo's configured method (squash/merge/rebase). Don't pick a different one.
4. Report `Merged: <commit or URL>`. Don't mark the work "done" in any tracker until the platform confirms the merge.

## Conflicts

1. Resolve only **mechanical** conflicts yourself: both sides added different lines, imports, formatting, lock files (regenerate from the manifest, never hand-edit).
2. A conflict where both sides changed the **same behaviour**: prepare a resolution on a separate branch, verify it, and report `Conflict:` with each hunk, both sides, your proposed resolution and its reason. Wait for explicit human approval of that resolution before pushing it to the PR branch. Approval from an earlier, different conflict doesn't count.
3. After resolving, re-run the full verification.

## Report

The first word is the outcome, so automation can act on it:

```
Opened | Merged | Conflict | Failed | Stopped: <one line>
<details: URL, commit, checks, conflict hunks, or the exact error>
```

`Failed` means the platform or a check refused; include the exact message. `Stopped` means the change was withdrawn or moved by someone else while you worked.
