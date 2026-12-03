---
name: keelcode-git
description: Professional Git and GitHub work that never loses anyone's code - branches, commits, pull requests, reviews, merge conflicts, releases, CI/CD and repository security. Use for any commit, branch, push, PR, merge, rebase, conflict, tag, release, CI setup, .gitignore or repository-settings task, and before running any git command that rewrites or deletes.
---

# Git and GitHub

## Quick card

1. **Look before you touch:** `git status` and `bash .agents/scripts/keelcode repo-check`. Know the branch, what's uncommitted, and what's unpushed.
2. **Never work on the default branch.** `git switch -c <type>/<short-topic>` (for example `feat/csv-export`, `fix/cart-discount`).
3. **Protect existing work.** Before anything risky, save it: commit, `git stash push -m "<why>"`, or `git branch backup/<topic>`. Never run a command from the *Destructive* list below unless the user explicitly asked for that exact action.
4. **Commit small and clean.** One logical change per commit. Stage on purpose (`git add <paths>`, not `git add -A` blindly). Read `git diff --staged` first. Follow the project's message style; the default is Conventional Commits: `type(scope): summary`.
5. **Keep secrets and junk out.** The pre-commit hook runs `git-safety.sh`, which blocks secrets, `.env` files, key files, conflict markers and huge files. If it blocks, fix the cause; never use `--no-verify`.
6. **Sync safely:** `git fetch`, then `git rebase origin/<default>` on *your own unpushed* branch, or `git merge origin/<default>` once others share it. Push with `git push -u origin <branch>`. After a rebase of your own pushed branch, use only `--force-with-lease`.
7. **Pull request:** do only the shipping job you were asked for (open, merge or resolve; see *Shipping jobs*). A clear title, what and why, how it was tested (the `keelcode verify` output), screenshots for UI, linked issue, small enough to review.
8. **Conflicts:** understand both sides, keep both intents, re-run every test, and never pick "ours/theirs" for a whole file without reading it. A behaviour conflict goes to the user.
9. **Releases:** SemVer tag `vX.Y.Z` on the default branch after CI passes, with a changelog entry. Tags are never moved or deleted.

The rest of this file explains each step. Read the part you need. Branching models, commit conventions, PR and review templates, CI/CD and repository security are in [references/playbook.md](references/playbook.md).

## Destructive commands

These can permanently lose work. Use them only when the user asked for that exact action in this task, and after saving a backup. In Claude Code, the KeelCode guard makes Claude ask before running them.

| Command | Risk | Use instead |
| --- | --- | --- |
| `git push --force` / `-f` | Erases commits on the remote, including other people's | `git push --force-with-lease`, only on your own branch |
| Any force-push to `main`/`master` | Rewrites history everyone depends on | A new commit, for example `git revert <sha>` |
| `git reset --hard` | Deletes uncommitted changes | `git stash push -m "..."`, or `git reset --soft` / `--mixed` |
| `git clean -f`, `-fd`, `-fdx` | Deletes untracked files | `git clean -n` first to list them |
| `git checkout -- .`, `git restore .`, `git checkout -f` | Discards all local edits | `git stash` |
| `git branch -D` | Deletes unmerged work | `git branch -d`, which refuses unmerged work |
| `git stash drop` / `clear` | Deletes stashed work | Leave it; or apply it first |
| `git commit/push --no-verify` | Skips the safety hooks | Fix what the hook reports |
| `git filter-branch`, `git filter-repo`, rebasing published commits | Rewrites shared history | Only with the team's agreement and a plan |
| `git tag -d`, deleting remote tags or branches | Breaks releases and other clones | Create a new tag or branch |
| `git reflog expire`, `git gc --prune=now` | Removes the recovery net | Leave git's housekeeping alone |
| `rm -rf .git` | Deletes all history | Never |

**Recovering lost work:** `git reflog` lists where every branch has been. `git branch rescue <sha>` brings a lost commit back. `git fsck --lost-found` finds dangling commits. Stashes that were dropped recently can often be found the same way.

## Branches

- Name them `<type>/<short-topic>` with lowercase words joined by hyphens (`feat/`, `fix/`, `docs/`, `refactor/`, `perf/`, `test/`, `chore/`, `hotfix/`), or follow the project's existing names. Add the issue number when there is one: `fix/142-cart-discount`.
- One branch per change. Delete it after merging (`git branch -d`, and on GitHub "Delete branch").
- Keep branches short-lived (days, not weeks). Sync with the default branch often so conflicts stay small.

## Commits

- **Atomic:** one logical change that builds and passes tests on its own. Don't mix formatting with logic or two features in one commit.
- **Message** (Conventional Commits unless the project does something else, which `keelcode repo-check` reports):
  ```
  fix(cart): apply discount as a percentage

  The total subtracted the discount as an amount, so 10% off 200 gave 190.
  Now it multiplies by (100 - percent) / 100. Adds a regression test.

  Closes #142
  ```
  The summary is 72 characters or fewer, in the imperative mood ("add", not "added"), with no full stop. The body says *why*. Mark breaking changes with `!` (`feat(api)!: ...`) and a `BREAKING CHANGE:` line.
- **Author:** commit as the user's configured identity. Don't add co-authors or trailers the user hasn't asked for.
- **Before committing:** `git diff --staged`, run the checks (`keelcode verify`), and make sure no debug output, commented-out code, secrets or generated files are included.
- **Fixing your last commit before it's pushed:** `git commit --amend`. After pushing, make a new commit instead.

## Syncing and history

- `git fetch` often. `git pull --rebase` keeps your local, unpushed commits on top of the remote ones without merge noise.
- **Rebase** only commits that exist only on your machine, or only on your own branch that nobody else uses. **Merge** once others build on the branch.
- Prefer whatever merge style the repository is configured for (squash, merge commit or rebase). Don't change it.
- Never rewrite `main`/`master`/`develop` or any release branch.

## Merge conflicts

1. `git status` lists the conflicted files. Read each hunk. `git log --merge -p <file>` shows the commits on both sides.
2. Work out what *each* side was trying to do, and write the result that keeps both intents. Sometimes that's neither version as-is.
3. Remove every `<<<<<<<`, `=======`, `>>>>>>>` marker. The pre-commit hook blocks leftovers.
4. Lock files: don't hand-edit them. Take one side and regenerate with the package manager (`npm install`, `pnpm install`, `poetry lock --no-update`, `cargo generate-lockfile`…).
5. Run the full suite and `keelcode verify`, then `git add` and continue (`git rebase --continue` or `git commit`).
6. If both sides changed the same *behaviour*, prepare the resolution on a separate branch, verify it, then report `Conflict:` with both versions and your proposed merge, and wait for the user's approval of *that* resolution before pushing it.
7. Lost? `git merge --abort` or `git rebase --abort` returns to the state before you started.

## Pull requests and reviews

- **Size:** aim for under about 400 changed lines. Split big work into stacked or sequential PRs.
- **Description:** what changed and why, how it was tested, risks and how to roll back, screenshots for UI, and `Closes #<issue>`.
- **Review:** use `keelcode-review` (correctness, edge cases and security, complexity, tests). Comment on the code, not the person. Mark nits as "nit:". Approve only after CI is green.
- **Responding:** answer every comment, push fixes as new commits during review (easier to re-review), and squash at merge if that's the project's style.

## Shipping jobs: open, merge, resolve

Shipping makes work visible to others or permanent. Do **only** the job you were asked for, and never take the next one by yourself.

| Job | Do it when | Never |
| --- | --- | --- |
| **Open** a PR | Verification passed and, for standard or high-risk work, review said Approved, on the latest commit | Merge in the same step |
| **Merge** | A human asked to merge *this* PR, or the project's merge queue invoked you, and the required approvals and green checks are present | Bypass branch protection, required reviews or failing checks |
| **Resolve** a conflict | A merge or rebase stopped on conflicts | Push a behaviour-changing resolution without the user's approval |

**Open:**
1. Make sure the branch is pushed and its tip is the commit that was verified and reviewed. If not, verify again.
2. Title in the project's style (see recent PRs), otherwise Conventional Commits.
3. Body: summary, spec link and the criteria covered, the `keelcode verify` result, what's not covered, assumptions, follow-ups, the last review verdict, and the project's PR template if it has one.
4. Open it with the tool available (`gh pr create`, `glab mr create`, or the platform's API or connector). No tool? Give the user the title, the body and the compare link.

**Merge:** re-read the PR (approvals, checks, mergeability, whether the base moved). If the base moved, update the branch the way the project does and verify again. Merge with the repository's configured method; don't pick a different one. Don't mark work done in a tracker until the platform confirms the merge.

**Report:** the first word is the outcome, so automation can act on it: `Opened: <URL>` · `Merged: <commit>` · `Conflict: <hunks, both sides, proposed resolution>` · `Failed: <exact error>` · `Stopped: <the change was withdrawn or moved>`. Then stop.

## Releases

- **SemVer:** `MAJOR.MINOR.PATCH`. Breaking change → major; new feature → minor; fix → patch.
- **Steps:** update `CHANGELOG.md` (Keep a Changelog style) and the version files → commit `chore(release): vX.Y.Z` → merge to default → wait for green CI → annotated tag `git tag -a vX.Y.Z -m "vX.Y.Z"` → `git push origin vX.Y.Z` → GitHub release with notes (`gh release create vX.Y.Z --notes-file ...`).
- **Hotfix:** branch from the release tag, fix with a test, release a patch, then bring the fix back to the default branch.
- Never move or delete a published tag. If a release is bad, release a new patch.

## CI/CD and repository security

The full checklists are in the playbook. The essentials:

- **CI** runs on every PR: install, lint, typecheck, tests (`.agents/recipes/checks.sh`), the KeelCode guards (`install.sh --ci` creates it) and a build. Merging needs green CI.
- **Branch protection** on the default branch: require PRs, reviews and status checks; block force-pushes and deletion.
- **Secrets** live in GitHub Actions secrets or a secret manager, never in the repo. Turn on secret scanning and push protection. Rotate any secret that was ever committed.
- **Dependencies:** Dependabot or Renovate for updates and alerts. Lock files committed.
- **Workflows:** least-privilege `permissions:`, pin third-party actions to a full commit SHA, and be careful with `pull_request_target`.
- **Ownership:** `CODEOWNERS`, `SECURITY.md`, a `LICENSE`, issue and PR templates.

## Report

```
Branch: <name> (from <base>) · Commits: <n>, <style> · Pushed: yes/no
Checks: keelcode verify RESULT: PASS · repo-check RESULT: PASS (<warnings>)
PR: <url or "not opened"> · Release: <tag or none>
Backups made: <branch/stash names, or none needed>
```
