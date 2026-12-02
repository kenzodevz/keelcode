# Git and GitHub playbook

Reference for `keelcode-git`. Use what fits the project. Its existing conventions win.

## Branching strategies

| Strategy | How it works | Fits |
| --- | --- | --- |
| **GitHub Flow** (default) | `main` is always deployable. Short feature branches → PR → review and CI → merge → deploy | Most web apps, small and medium teams, continuous deployment |
| **Trunk-based** | Very short branches (hours to a day) or direct small commits behind feature flags | Mature teams with strong CI and feature flags |
| **Git Flow** | `main` (releases) + `develop` (integration) + `feature/`, `release/`, `hotfix/` branches | Versioned products with scheduled releases, mobile apps, libraries supporting several versions |
| **Release branches** | `release/1.4` cut from `main` for stabilising and patching | Products that maintain several versions |

Pick the simplest one that works. Don't switch a project's strategy unasked; record it in the profile.

## Commit message convention (Conventional Commits)

```
<type>(<optional scope>)<!>: <summary in imperative mood, 72 characters or fewer>

<body: why the change, what it affects, wrapped at 72>

<footer: Closes #123, BREAKING CHANGE: ..., Refs: ...>
```

| Type | For | SemVer effect |
| --- | --- | --- |
| `feat` | A new feature for users | minor |
| `fix` | A bug fix | patch |
| `perf` | Faster, with the same behaviour | patch |
| `refactor` | Code change with no behaviour change | none |
| `docs` | Documentation only | none |
| `test` | Tests only | none |
| `build` | Build system, dependencies | none |
| `ci` | CI configuration | none |
| `style` | Formatting only | none |
| `chore` | Maintenance, releases | none |
| `revert` | Reverts an earlier commit | depends |

`!` or a `BREAKING CHANGE:` footer → major.

## .gitignore essentials

Always: `.env`, `.env.*` (but keep `!.env.example`), `*.log`, `.DS_Store`, `Thumbs.db`, editor folders (`.idea/`, `.vscode/*` except shared settings), and coverage output.

| Stack | Add |
| --- | --- |
| Node | `node_modules/`, `dist/`, `build/`, `.next/`, `.nuxt/`, `.turbo/`, `coverage/` |
| Python | `__pycache__/`, `*.pyc`, `.venv/`, `venv/`, `.pytest_cache/`, `.mypy_cache/`, `*.egg-info/`, `dist/` |
| Go | `/bin/`, the compiled binary name, `coverage.out` |
| Rust | `target/` |
| Java/Kotlin | `target/`, `build/`, `.gradle/`, `*.class` |
| .NET | `bin/`, `obj/` |
| PHP | `vendor/` (unless the project deploys it) |
| Mobile | `ios/Pods/`, `android/.gradle/`, `*.keystore` (keystores are secrets) |

A file is already tracked and should be ignored? Add it to `.gitignore`, then `git rm --cached <file>` (the file stays on disk), and commit.

## Pull request template

```markdown
## What and why
<1–3 sentences; link the issue: Closes #123>

## How it was tested
<keelcode verify output, test names, manual steps>

## Screenshots
<before / after, for UI changes>

## Risk and rollback
<what could break, how to undo: revert this PR, feature flag, migration down>

## Checklist
- [ ] Tests added or updated, all green
- [ ] No secrets, debug code or unrelated changes
- [ ] Docs and changelog updated if user-visible
```

Save it as `.github/pull_request_template.md`.

## Code review checklist

- **Correctness:** does it do what the issue or spec says, including errors and edge cases?
- **Tests:** do the tests fail without the change? Are the edge cases covered?
- **Security:** is input validated, are authorisation checks present, are there no secrets or injection risks?
- **Design:** is it the simplest approach that fits the codebase's patterns? Is any code duplicated?
- **Readability:** are names, function sizes and comments clear, and do comments say why?
- **Operations:** logging, migrations safe both ways, performance on large data.
- **Tone:** be specific, kind and actionable. Separate blocking comments from "nit:" ones.

## Release management

- `CHANGELOG.md` in Keep a Changelog style: `## [1.4.0] - 2026-12-02`, with sections Added / Changed / Fixed / Removed / Security, and an *Unreleased* section at the top during development.
- Annotated tags only: `git tag -a v1.4.0 -m "v1.4.0"`. Sign them (`-s`) if the project signs.
- Automate when the project is ready: release-please, semantic-release or changesets generate versions and changelogs from Conventional Commits.
- Pre-releases: `v2.0.0-rc.1`. Mark them as a pre-release on GitHub.

## CI/CD (GitHub Actions)

A minimal, safe workflow shape:

```yaml
name: CI
on:
  pull_request:
  push:
    branches: [main]
permissions:
  contents: read            # least privilege; widen per job only when needed
concurrency:
  group: ci-${{ github.ref }}
  cancel-in-progress: true
jobs:
  test:
    runs-on: ubuntu-latest
    timeout-minutes: 15
    steps:
      - uses: actions/checkout@<full-commit-sha>   # pin third-party actions to a SHA
      - uses: actions/setup-node@<full-commit-sha>
        with: { node-version-file: .nvmrc, cache: npm }
      - run: npm ci
      - run: bash .agents/recipes/checks.sh
```

- Deploy only from the default branch or tags, through protected **environments** with required reviewers for production.
- Store credentials in Actions secrets or environments, or better, use OIDC to the cloud provider (no long-lived keys).
- Never print secrets. Avoid `pull_request_target` with code checked out from forks.
- Cache dependencies; set `timeout-minutes`; make jobs re-runnable.

## Repository security checklist

| Setting | Where |
| --- | --- |
| Branch protection or rulesets on `main`: require PR, 1+ approval, status checks, conversation resolution; block force-push and deletion | Settings → Rules / Branches |
| Secret scanning and push protection | Settings → Code security |
| Dependabot alerts, security updates and version updates (`.github/dependabot.yml`) | Settings → Code security |
| Code scanning (CodeQL) for supported languages | Security → Code scanning |
| `CODEOWNERS` for sensitive paths (auth, payments, infra) | `.github/CODEOWNERS` |
| `SECURITY.md` with how to report vulnerabilities | repo root or `.github/` |
| Two-factor authentication for all members | Organization settings |
| Signed commits, if the team requires them | Rules → Require signed commits |
| Least-privilege access for teams, deploy keys and apps | Settings → Collaborators, Deploy keys, GitHub Apps |

Agents describe these settings to the user. They don't change repository or organization settings without explicit instruction.

## Useful safe commands

| Need | Command |
| --- | --- |
| What changed? | `git status`, `git diff`, `git diff --staged` |
| History, compact | `git log --oneline --graph --decorate -20` |
| Who changed this line? | `git blame -L 40,60 <file>` |
| Undo the last commit, keep the changes | `git reset --soft HEAD~1` (only if not pushed) |
| Undo a pushed commit | `git revert <sha>` |
| Unstage a file | `git restore --staged <file>` |
| Save work temporarily | `git stash push -m "why"`; `git stash list`; `git stash apply` |
| Find which commit broke it | `git bisect start; git bisect bad; git bisect good <sha>; git bisect run <test command>` |
| Recover a lost commit | `git reflog`, then `git branch rescue <sha>` |
| See the remote state without changing anything | `git fetch --prune`, `git log HEAD..origin/main --oneline` |
