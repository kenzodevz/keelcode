---
name: keelcode-git
description: Safe Git and GitHub work. Use for commits, branches, pushes, PRs, merges, rebases, conflicts, releases, CI, .gitignore, and before any git command that rewrites or deletes.
---

# Git and GitHub

## Quick card

1. **Look before you touch:** `git status` and `bash .agents/scripts/keelcode repo-check`. Know the branch, what's uncommitted, and what's unpushed.
2. **Never work on the default branch.** `git switch -c <type>/<short-topic>` (for example `feat/csv-export`, `fix/cart-discount`).
3. **Protect existing work.** Before anything risky, save it: commit, `git stash push -m "<why>"`, or `git branch backup/<topic>`. Never run a command from the *Destructive* list in references/guide.md unless the user explicitly asked for that exact action.
4. **Commit small and clean.** One logical change per commit. Stage on purpose (`git add <paths>`, not `git add -A` blindly). Read `git diff --staged` first. Follow the project's message style; the default is Conventional Commits: `type(scope): summary`.
5. **Keep secrets and junk out.** The pre-commit hook runs `git-safety.sh`, which blocks secrets, `.env` files, key files, conflict markers and huge files. If it blocks, fix the cause; never use `--no-verify`.
6. **Sync safely:** `git fetch`, then `git rebase origin/<default>` on *your own unpushed* branch, or `git merge origin/<default>` once others share it. Push with `git push -u origin <branch>`. After a rebase of your own pushed branch, use only `--force-with-lease`.
7. **Pull request:** do only the shipping job you were asked for (open, merge or resolve; see *Shipping jobs*). A clear title, what and why, how it was tested (the `keelcode verify` output), screenshots for UI, linked issue, small enough to review.
8. **Conflicts:** understand both sides, keep both intents, re-run every test, and never pick "ours/theirs" for a whole file without reading it. A behaviour conflict goes to the user.
9. **Releases:** SemVer tag `vX.Y.Z` on the default branch after CI passes, with a changelog entry. Tags are never moved or deleted.

Details, reasons and examples for each step: [references/guide.md](references/guide.md). Open it only when a step is unclear.
