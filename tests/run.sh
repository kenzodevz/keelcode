#!/usr/bin/env bash
# Tests for install.sh and validate-skills.sh. Each test installs into a fresh temp dir.
# Usage: tests/run.sh      Exit 0 when all pass.
set -u
ROOT=$(cd "$(dirname "$0")/.." && pwd)
INSTALL="$ROOT/install.sh"
export KEELCODE_NO_UPDATE_CHECK=1   # no network in tests; the update-notice test turns it back on
pass=0; failed=0; current=""

t() { current=$1; [ -z "${GITHUB_ACTIONS:-}" ] || printf '== %s  %s\n' "$(date +%T)" "$1"; }
ok() { pass=$((pass + 1)); }
no() { failed=$((failed + 1)); printf 'FAIL [%s] %s\n' "$current" "$1"; [ -z "${GITHUB_ACTIONS:-}" ] || printf '::error title=%s::%s\n' "$current" "$1"; }
assert_file() { [ -f "$1" ] && ok || no "missing file $1"; }
assert_nofile() { [ ! -e "$1" ] && ok || no "should not exist: $1"; }
assert_grep() { grep -q -- "$2" "$1" 2>/dev/null && ok || no "'$2' not in $1"; }
assert_nogrep() { ! grep -q -- "$2" "$1" 2>/dev/null && ok || no "'$2' unexpectedly in $1"; }
assert_count() { local n; n=$(grep -c -- "$2" "$1" 2>/dev/null || true); [ "$n" = "$3" ] && ok || no "expected $3 x '$2' in $1, got $n"; }
fresh() { mktemp -d; }
ago() { python3 -I -c "import os,sys,time; t=time.time()-int(sys.argv[1])*86400; [os.utime(f,(t,t)) for f in sys.argv[2:]]" "$@"; }   # ago DAYS FILE...: portable touch -d
inst() { bash "$INSTALL" "$@" >/tmp/keelcode-install.log 2>&1; }

# 1. Fresh install, all agents
t "fresh-all"
D=$(fresh); inst --target "$D" --agents all || no "installer exit $?"
assert_file "$D/AGENTS.md"
assert_count "$D/AGENTS.md" "<!-- keelcode:begin" 1
assert_grep "$D/AGENTS.md" "## Project notes"
[ "$(ls -d "$D"/.agents/skills/keelcode-* | wc -l | tr -d ' ')" = "15" ] && ok || no "expected 15 skills"
sh "$D/.agents/scripts/validate-skills.sh" >/dev/null && ok || no "installed skills invalid"
assert_file "$D/.agents/project/profile.md"
assert_file "$D/.agents/project/lessons.md"
assert_grep "$D/CLAUDE.md" "^@AGENTS.md"
assert_file "$D/.claude/skills/keelcode-tdd/SKILL.md"
assert_file "$D/.claude/skills/keelcode-tdd/references/writing-good-tests.md"
[ "$(ls "$D"/.claude/agents/keelcode-review-*.md | wc -l | tr -d ' ')" = "5" ] && ok || no "expected 5 claude agents"
assert_grep "$D/.gemini/settings.json" "AGENTS.md"
assert_file "$D/.cursor/rules/keelcode.mdc"
assert_grep "$D/.github/copilot-instructions.md" "keelcode:begin"
assert_file "$D/.windsurf/rules/keelcode.md"
assert_file "$D/.clinerules/keelcode.md"
assert_grep "$D/.aider.conf.yml" "AGENTS.md"
rm -rf "$D"

# 2. Existing AGENTS.md / CLAUDE.md preserved; re-run is idempotent
t "existing-and-idempotent"
D=$(fresh)
printf '# My rules\nUse tabs.\n' > "$D/AGENTS.md"
printf '# Claude\nBe terse.\n' > "$D/CLAUDE.md"
inst --target "$D" --agents claude || no "first run exit"
inst --target "$D" --agents claude || no "second run exit"
assert_grep "$D/AGENTS.md" "Use tabs."
assert_count "$D/AGENTS.md" "<!-- keelcode:begin" 1
assert_count "$D/AGENTS.md" "<!-- keelcode:end -->" 1
assert_grep "$D/CLAUDE.md" "Be terse."
assert_count "$D/CLAUDE.md" "^@AGENTS.md" 1
rm -rf "$D"

# 3. Project memory survives reinstall; stale managed block gets replaced
t "memory-preserved"
D=$(fresh); inst --target "$D" --agents codex
printf 'REAL PROFILE\n' > "$D/.agents/project/profile.md"
printf 'my lesson\n' > "$D/.agents/project/lessons.md"
mkdir -p "$D/.agents/recipes"; printf 'my recipe\n' > "$D/.agents/recipes/verify.md"
sed -i.bak 's/## KeelCode/## OLD BLOCK/' "$D/AGENTS.md" && rm -f "$D/AGENTS.md.bak"
inst --target "$D" --agents codex
assert_grep "$D/.agents/project/profile.md" "REAL PROFILE"
assert_grep "$D/.agents/project/lessons.md" "my lesson"
assert_grep "$D/.agents/recipes/verify.md" "my recipe"
assert_nogrep "$D/AGENTS.md" "OLD BLOCK"
assert_grep "$D/AGENTS.md" "## KeelCode"
rm -rf "$D"

# 4. User's own skills untouched; stale keelcode-* files removed
t "user-skills-untouched"
D=$(fresh); mkdir -p "$D/.agents/skills/my-skill" "$D/.claude/skills/mine"
printf -- '---\nname: my-skill\ndescription: x\n---\n' > "$D/.agents/skills/my-skill/SKILL.md"
printf 'x\n' > "$D/.claude/skills/mine/SKILL.md"
inst --target "$D" --agents claude
printf 'stale\n' > "$D/.agents/skills/keelcode-tdd/OLD.md"
inst --target "$D" --agents claude
assert_file "$D/.agents/skills/my-skill/SKILL.md"
assert_file "$D/.claude/skills/mine/SKILL.md"
assert_nofile "$D/.agents/skills/keelcode-tdd/OLD.md"
rm -rf "$D"

# 5. Gemini settings merged, other keys kept
t "gemini-merge"
D=$(fresh); mkdir -p "$D/.gemini"
printf '{"theme":"Dracula","context":{"fileName":"GEMINI.md"}}\n' > "$D/.gemini/settings.json"
inst --target "$D" --agents gemini
assert_grep "$D/.gemini/settings.json" "Dracula"
assert_grep "$D/.gemini/settings.json" "AGENTS.md"
assert_grep "$D/.gemini/settings.json" "GEMINI.md"
inst --target "$D" --agents gemini
assert_count "$D/.gemini/settings.json" "AGENTS.md" 1
rm -rf "$D"

# 6. Existing aider config without AGENTS.md is not rewritten, user is told
t "aider-existing"
D=$(fresh); printf 'model: x\n' > "$D/.aider.conf.yml"
inst --target "$D" --agents aider
assert_nogrep "$D/.aider.conf.yml" "AGENTS.md"
assert_grep /tmp/keelcode-install.log "aider"
rm -rf "$D"

# 7. Cline as a single file
t "cline-file"
D=$(fresh); printf 'my cline rules\n' > "$D/.clinerules"
inst --target "$D" --agents cline
[ -f "$D/.clinerules" ] && ok || no ".clinerules should stay a file"
assert_grep "$D/.clinerules" "my cline rules"
assert_grep "$D/.clinerules" "keelcode:begin"
rm -rf "$D"

# 8. Dry run writes nothing
t "dry-run"
D=$(fresh); inst --target "$D" --agents all --dry-run || no "dry-run exit"
[ -z "$(ls -A "$D")" ] && ok || no "dry-run wrote files: $(ls -A "$D")"
rm -rf "$D"

# 9. Default agents = claude, codex, gemini (+ detected); cursor only when detected
t "defaults"
D=$(fresh); inst --target "$D"
assert_file "$D/CLAUDE.md"
assert_file "$D/.gemini/settings.json"
assert_nofile "$D/.cursor"
rm -rf "$D"
D=$(fresh); mkdir -p "$D/.cursor"; inst --target "$D"
assert_file "$D/.cursor/rules/keelcode.mdc"
rm -rf "$D"

# 10. Uninstall removes managed parts, keeps user content and project memory
t "uninstall"
D=$(fresh); printf '# Mine\nkeep me\n' > "$D/AGENTS.md"
inst --target "$D" --agents all
printf 'REAL\n' > "$D/.agents/project/profile.md"
inst --target "$D" --uninstall || no "uninstall exit"
assert_grep "$D/AGENTS.md" "keep me"
assert_nogrep "$D/AGENTS.md" "keelcode:begin"
assert_nofile "$D/.agents/skills/keelcode-tdd"
assert_nofile "$D/.claude/skills/keelcode-tdd"
assert_nofile "$D/.claude/agents/keelcode-review-lead.md"
assert_nofile "$D/.cursor/rules/keelcode.mdc"
assert_grep "$D/.agents/project/profile.md" "REAL"
assert_nogrep "$D/CLAUDE.md" "@AGENTS.md"
rm -rf "$D"

# 11. Bad arguments fail loudly
t "bad-args"
D=$(fresh)
bash "$INSTALL" --target "$D" --agents nope >/dev/null 2>&1 && no "unknown agent accepted" || ok
bash "$INSTALL" --target "$D/does-not-exist" >/dev/null 2>&1 && no "missing target accepted" || ok
rm -rf "$D"

# 12. Validator catches broken skills
t "validator"
D=$(fresh); mkdir -p "$D/x-skill"; printf -- '---\nname: y-skill\ndescription: d\n---\n' > "$D/x-skill/SKILL.md"
sh "$ROOT/template/.agents/scripts/validate-skills.sh" "$D" >/dev/null && no "mismatched name accepted" || ok
rm -rf "$D"

# ---------- guards ----------
SCRIPTS="$ROOT/template/.agents/scripts"
GUARD="$SCRIPTS/guard-tests.sh"
EVID="$SCRIPTS/check-evidence.sh"
gitrepo() { # fresh git repo with one commit on main
  local d; d=$(mktemp -d)
  git -C "$d" init -q -b main
  git -C "$d" config user.email t@t; git -C "$d" config user.name t
  printf 'x\n' > "$d/README"; git -C "$d" add -A; git -C "$d" commit -qm init
  echo "$d"
}
stage() { # stage REPO PATH CONTENT
  mkdir -p "$(dirname "$1/$2")"; printf '%s\n' "$3" > "$1/$2"; git -C "$1" add "$2"
}
guard_rc() { (cd "$1" && bash "$GUARD" "${@:2}" >/tmp/keelcode-guard.log 2>&1); echo $?; }

t "guard-focus"
R=$(gitrepo); stage "$R" src/cart.test.ts "it.only('adds item', () => {})"
[ "$(guard_rc "$R")" = 1 ] && ok || no "it.only not blocked"
assert_grep /tmp/keelcode-guard.log "src/cart.test.ts:1"
rm -rf "$R"

t "guard-allow-marker"
R=$(gitrepo); stage "$R" src/cart.test.ts "it.skip('slow on CI', () => {}) // keelcode-allow: tracked in #88"
[ "$(guard_rc "$R")" = 0 ] && ok || no "keelcode-allow marker ignored"
rm -rf "$R"

t "guard-non-test-file"
R=$(gitrepo); stage "$R" src/util.ts "export const pick = list.only(1)"
[ "$(guard_rc "$R")" = 0 ] && ok || no "non-test file flagged"
rm -rf "$R"

t "guard-languages"
for case in "tests/test_api.py|@pytest.mark.skip(reason='later')" \
            "pkg/api/api_test.go|	t.Skip(\"later\")" \
            "src/lib.rs.test.rs|#[ignore]" \
            "spec/models/user_spec.rb|  xit 'works' do" \
            "src/AppTest.java|  @Disabled" \
            "e2e/login.spec.ts|test.setTimeout(120000)" \
            "src/x.test.js|jest.retryTimes(3)" \
            "tests/test_db.py|@pytest.mark.flaky(reruns=3)"; do
  R=$(gitrepo); stage "$R" "${case%%|*}" "${case#*|}"
  [ "$(guard_rc "$R")" = 1 ] && ok || no "not blocked: $case"
  rm -rf "$R"
done

t "guard-removal-is-fine"
R=$(gitrepo); stage "$R" a.test.ts "it.skip('x', () => {})"; git -C "$R" commit -qm skip --no-verify
stage "$R" a.test.ts "it('x', () => {})"
[ "$(guard_rc "$R")" = 0 ] && ok || no "removing a skip was blocked"
rm -rf "$R"

t "guard-deleted-test-warns"
R=$(gitrepo); stage "$R" a.test.ts "it('x', () => {})"; git -C "$R" commit -qm add
git -C "$R" rm -q a.test.ts
[ "$(guard_rc "$R")" = 0 ] && ok || no "deletion should warn, not fail"
assert_grep /tmp/keelcode-guard.log "deleted test file: a.test.ts"
rm -rf "$R"

t "guard-base-mode"
R=$(gitrepo); git -C "$R" checkout -qb feature
stage "$R" a.spec.ts "describe.only('x', () => {})"; git -C "$R" commit -qm focus
[ "$(guard_rc "$R" --base main)" = 1 ] && ok || no "--base missed committed .only"
[ "$(guard_rc "$R" --base feature)" = 0 ] && ok || no "--base same ref should be clean"
rm -rf "$R"

# ---------- spec evidence ----------
spec() { # spec REPO DIR STATUS ROWS...
  local r=$1 d=$2 s=$3; shift 3
  mkdir -p "$r/docs/specs/$d"
  { printf '# %s\n\nStatus: %s\n\n| ID | Given | When | Then |\n| --- | --- | --- | --- |\n' "$d" "$s"
    for row in "$@"; do printf '%s\n' "$row"; done; } > "$r/docs/specs/$d/spec.md"
}
evid_rc() { (cd "$1" && bash "$EVID" "${@:2}" >/tmp/keelcode-evid.log 2>&1); echo $?; }

t "evidence-missing"
R=$(gitrepo)
spec "$R" 142-csv Implemented "| AC-1 | a | b | c |" "| AC-2 | a | b | c |"
stage "$R" src/csv.test.ts "test('142:AC-1 header row', () => {})"
[ "$(evid_rc "$R")" = 1 ] && ok || no "missing AC-2 not reported"
assert_grep /tmp/keelcode-evid.log "142:AC-2"
assert_nogrep /tmp/keelcode-evid.log "MISSING 142:AC-1"
stage "$R" src/csv.test.ts "test('142:AC-1 header', () => {}); test('142:AC-2 rows', () => {})"
[ "$(evid_rc "$R")" = 0 ] && ok || no "complete spec reported missing"
rm -rf "$R"

t "evidence-exact-ids"
R=$(gitrepo)
spec "$R" 7-x Implemented "| AC-1 | a | b | c |" "| AC-10 | a | b | c |"
stage "$R" tests/test_x.py "def test_ac10():  # 7:AC-10"
[ "$(evid_rc "$R")" = 1 ] && ok || no "7:AC-10 wrongly satisfied 7:AC-1"
assert_grep /tmp/keelcode-evid.log "7:AC-1$"
stage "$R" tests/test_y.py "def test_ac10():  # 17:AC-1"
[ "$(evid_rc "$R")" = 1 ] && ok || no "17:AC-1 wrongly satisfied 7:AC-1"
rm -rf "$R"

t "evidence-scope"
R=$(gitrepo)
spec "$R" 9-draft Draft "| AC-1 | a | b | c |"
spec "$R" 10-man Implemented "| AC-1 | a | b | c (manual) |"
stage "$R" src/notes.ts "// 11:AC-1 mentioned in production code"
spec "$R" 11-prod Implemented "| AC-1 | a | b | c |"
[ "$(evid_rc "$R")" = 1 ] && ok || no "reference in non-test file counted"
assert_nogrep /tmp/keelcode-evid.log "9:AC-1"
assert_nogrep /tmp/keelcode-evid.log "10:AC-1"
[ "$(evid_rc "$R" docs/specs/9-draft/spec.md)" = 1 ] && ok || no "explicit draft spec not checked"
rm -rf "$R"

t "evidence-no-specs"
R=$(gitrepo)
[ "$(evid_rc "$R")" = 0 ] && ok || no "no specs should pass"
rm -rf "$R"

# ---------- installer: checks, hooks, CI ----------
t "install-checks-seeded"
D=$(fresh); inst --target "$D" --agents codex
assert_file "$D/.agents/scripts/guard-tests.sh"
[ -x "$D/.agents/scripts/keelcode" ] && ok || no "keelcode helper not installed executable"
assert_file "$D/.agents/scripts/design-diff.py"
assert_file "$D/.agents/scripts/check-evidence.sh"
[ -x "$D/.agents/recipes/checks.sh" ] && ok || no "checks.sh not executable"
bash "$D/.agents/recipes/checks.sh" >/tmp/keelcode-checks.log 2>&1 && ok || no "unconfigured checks.sh should exit 0"
assert_grep /tmp/keelcode-checks.log "not configured"
printf '#!/usr/bin/env bash\necho mine\n' > "$D/.agents/recipes/checks.sh"
inst --target "$D" --agents codex
assert_grep "$D/.agents/recipes/checks.sh" "echo mine"
rm -rf "$D"

t "install-hooks"
R=$(gitrepo); inst --target "$R" --agents codex --hooks || no "--hooks exit"
[ -x "$R/.git/hooks/pre-commit" ] && ok || no "hook not executable"
stage "$R" a.test.ts "it.only('x', () => {})"
git -C "$R" commit -qm focus >/dev/null 2>&1 && no "hook did not block it.only" || ok
git -C "$R" reset -q a.test.ts
inst --target "$R" --agents codex --hooks
assert_count "$R/.git/hooks/pre-commit" "^# keelcode-guard" 1
rm -rf "$R"

t "install-hooks-foreign"
R=$(gitrepo); printf '#!/bin/sh\necho theirs\n' > "$R/.git/hooks/pre-commit"
inst --target "$R" --agents codex --hooks
assert_nogrep "$R/.git/hooks/pre-commit" "guard-tests"
assert_grep /tmp/keelcode-install.log "pre-commit"
rm -rf "$R"

t "install-hooks-no-git"
D=$(fresh); inst --target "$D" --agents codex --hooks || no "--hooks outside git should not fail"
assert_grep /tmp/keelcode-install.log "not a git repository"
rm -rf "$D"

t "install-ci"
D=$(fresh); inst --target "$D" --agents codex --ci
assert_file "$D/.github/workflows/keelcode-guards.yml"
assert_grep "$D/.github/workflows/keelcode-guards.yml" "guard-tests.sh"
assert_grep "$D/.github/workflows/keelcode-guards.yml" "check-evidence.sh"
assert_grep "$D/.github/workflows/keelcode-guards.yml" "checks.sh"
printf '# mine\n' >> "$D/.github/workflows/keelcode-guards.yml"
inst --target "$D" --agents codex --ci
assert_grep "$D/.github/workflows/keelcode-guards.yml" "# mine"
rm -rf "$D"

t "uninstall-guards"
R=$(gitrepo); inst --target "$R" --agents codex --hooks --ci
inst --target "$R" --uninstall
assert_nofile "$R/.git/hooks/pre-commit"
assert_nofile "$R/.github/workflows/keelcode-guards.yml"
assert_nofile "$R/.agents/scripts/guard-tests.sh"
assert_nofile "$R/.agents/scripts/keelcode"
assert_nofile "$R/.agents/scripts/design-diff.py"
assert_file "$R/.agents/recipes/checks.sh"
rm -rf "$R"

# ---------- small-model support ----------
AE="$SCRIPTS/keelcode"
ae_rc() { (cd "$1" && bash "$AE" "${@:2}" >/tmp/keelcode-cli.log 2>&1); echo $?; }

t "keelcode-help"
D=$(fresh)
[ "$(ae_rc "$D" commands)" = 0 ] && ok || no "keelcode commands failed"
assert_grep /tmp/keelcode-cli.log "discover"
[ "$(ae_rc "$D" nonsense)" = 2 ] && ok || no "unknown subcommand should exit 2"
rm -rf "$D"

t "keelcode-discover-node"
R=$(gitrepo)
printf '{"name":"shop","scripts":{"test":"vitest run","lint":"eslint .","typecheck":"tsc --noEmit","build":"next build"},"dependencies":{"next":"15.0.0"},"devDependencies":{"vitest":"2.0.0"}}\n' > "$R/package.json"
: > "$R/pnpm-lock.yaml"; printf '20\n' > "$R/.nvmrc"
printf 'DATABASE_URL=postgres://user:SECRETPASS@db/x\nSTRIPE_KEY=sk_live_abc\n# comment\n' > "$R/.env.example"
mkdir -p "$R/src/app/api/billing" "$R/.github/workflows"; : > "$R/src/app/api/billing/route.ts"; : > "$R/src/cart.test.ts"
printf 'on: push\n' > "$R/.github/workflows/ci.yml"
[ "$(ae_rc "$R" discover)" = 0 ] && ok || no "discover failed"
assert_grep /tmp/keelcode-cli.log "pnpm"
assert_grep /tmp/keelcode-cli.log "pnpm install --frozen-lockfile"
assert_grep /tmp/keelcode-cli.log "pnpm run lint"
assert_grep /tmp/keelcode-cli.log "pnpm run typecheck"
assert_grep /tmp/keelcode-cli.log "pnpm test"
assert_grep /tmp/keelcode-cli.log "next"
assert_grep /tmp/keelcode-cli.log "DATABASE_URL"
assert_nogrep /tmp/keelcode-cli.log "SECRETPASS"
assert_nogrep /tmp/keelcode-cli.log "sk_live"
assert_grep /tmp/keelcode-cli.log "src/app/api/billing"
assert_grep /tmp/keelcode-cli.log ".github/workflows/ci.yml"
assert_nofile "$R/.agents/project/facts.md"
mkdir -p "$R/.agents/project"
[ "$(ae_rc "$R" discover --write)" = 0 ] && ok || no "discover --write failed"
assert_grep "$R/.agents/project/facts.md" "pnpm test"
rm -rf "$R"

t "keelcode-discover-python-go-rust"
R=$(gitrepo)
printf '[project]\nname="api"\ndependencies=["fastapi"]\n[dependency-groups]\ndev=["pytest","ruff","mypy"]\n[tool.ruff]\n' > "$R/pyproject.toml"; : > "$R/uv.lock"
[ "$(ae_rc "$R" discover)" = 0 ] && ok || no "python discover failed"
assert_grep /tmp/keelcode-cli.log "uv"
assert_grep /tmp/keelcode-cli.log "pytest"
assert_grep /tmp/keelcode-cli.log "ruff check"
rm -rf "$R"
R=$(gitrepo); printf 'module x\n\ngo 1.23\n' > "$R/go.mod"
ae_rc "$R" discover >/dev/null; assert_grep /tmp/keelcode-cli.log "go test ./..."
rm -rf "$R"
R=$(gitrepo); printf '[package]\nname="x"\n' > "$R/Cargo.toml"
ae_rc "$R" discover >/dev/null; assert_grep /tmp/keelcode-cli.log "cargo test"
rm -rf "$R"

t "keelcode-spec-new"
R=$(gitrepo); inst --target "$R" --agents codex
[ "$(ae_rc "$R" spec new 142 invoice-csv-export "Invoice CSV export")" = 0 ] && ok || no "spec new failed"
assert_file "$R/docs/specs/142-invoice-csv-export/spec.md"
assert_file "$R/docs/specs/142-invoice-csv-export/plan.md"
assert_grep "$R/docs/specs/142-invoice-csv-export/spec.md" "^# 142: Invoice CSV export"
assert_grep "$R/docs/specs/142-invoice-csv-export/spec.md" "^Status: Draft$"
assert_nogrep "$R/docs/specs/142-invoice-csv-export/spec.md" "<ID>"
[ "$(ae_rc "$R" spec new 142 invoice-csv-export "Again")" = 1 ] && ok || no "spec new overwrote existing spec"
[ "$(ae_rc "$R" spec new "bad id" x "T")" = 2 ] && ok || no "invalid id accepted"
rm -rf "$R"

t "keelcode-verify"
R=$(gitrepo); inst --target "$R" --agents codex
git -C "$R" add -A; git -C "$R" commit -qm aes
[ "$(ae_rc "$R" verify --base main)" = 0 ] && ok || no "verify with unconfigured checks should pass"
assert_grep /tmp/keelcode-cli.log "Checks: not configured"
assert_grep /tmp/keelcode-cli.log "Guard: clean"
assert_grep /tmp/keelcode-cli.log "Evidence: pass"
printf '#!/usr/bin/env bash\necho "Tests  3 passed"\necho "FAIL src/a.test.ts boom-detail"\nexit 1\n' > "$R/.agents/recipes/checks.sh"
[ "$(ae_rc "$R" verify --base main)" = 1 ] && ok || no "failing checks not reported"
assert_grep /tmp/keelcode-cli.log "Checks: fail"
assert_grep /tmp/keelcode-cli.log "boom-detail"
printf '#!/usr/bin/env bash\necho ok\n' > "$R/.agents/recipes/checks.sh"
git -C "$R" checkout -qb feat; stage "$R" a.test.ts "it.only('x', () => {})"; git -C "$R" commit -qm f --no-verify
[ "$(ae_rc "$R" verify --base main)" = 1 ] && ok || no "guard failure not reported by verify"
assert_grep /tmp/keelcode-cli.log "Guard: blocked"
assert_grep /tmp/keelcode-cli.log "Checks: pass"
[ "$(ae_rc "$R" verify)" = 1 ] && ok || no "verify without --base should auto-detect main as base"
rm -rf "$R"

t "validator-quick-card"
D=$(fresh); mkdir -p "$D/no-card" "$D/long-card" "$D/good-card"
printf -- '---\nname: no-card\ndescription: d\n---\n# T\nbody\n' > "$D/no-card/SKILL.md"
{ printf -- '---\nname: long-card\ndescription: d\n---\n# T\n\n## Quick card\n'; for i in $(seq 1 40); do echo "$i. step"; done; printf '\n## Details\n'; } > "$D/long-card/SKILL.md"
printf -- '---\nname: good-card\ndescription: d\n---\n# T\n\n## Quick card\n1. do\n\n## Details\n' > "$D/good-card/SKILL.md"
sh "$ROOT/template/.agents/scripts/validate-skills.sh" "$D" > /tmp/keelcode-val.log 2>&1 && no "missing/long quick card accepted" || ok
assert_grep /tmp/keelcode-val.log "no-card: missing"
assert_grep /tmp/keelcode-val.log "long-card: quick card"
assert_nogrep /tmp/keelcode-val.log "good-card"
rm -rf "$D"

t "tier-small"
D=$(fresh); inst --target "$D" --agents codex --tier small || no "tier small exit"
assert_grep "$D/AGENTS.md" "compact"
blk=$(sed -n '/<!-- keelcode:begin/,/<!-- keelcode:end -->/p' "$D/AGENTS.md" | wc -l | tr -d ' ')
[ "$blk" -le 70 ] && ok || no "small block too long: $blk lines"
inst --target "$D" --agents codex
assert_nogrep "$D/AGENTS.md" "compact"
assert_count "$D/AGENTS.md" "<!-- keelcode:begin" 1
bash "$INSTALL" --target "$D" --tier huge >/dev/null 2>&1 && no "bad tier accepted" || ok
rm -rf "$D"

# ---------- Claude Code plugin ----------
t "plugin-layout"
assert_file "$ROOT/.claude-plugin/plugin.json"
assert_file "$ROOT/.claude-plugin/marketplace.json"
[ "$(ls -d "$ROOT"/skills/keelcode-* | wc -l | tr -d ' ')" = "16" ] && ok || no "expected 15 skills + keelcode-setup in skills/"
[ "$(ls "$ROOT"/agents/keelcode-review-*.md | wc -l | tr -d ' ')" = "5" ] && ok || no "expected 5 agents in agents/"
assert_nofile "$ROOT/template/.agents/skills"
sh "$ROOT/template/.agents/scripts/validate-skills.sh" "$ROOT/skills" >/dev/null && ok || no "plugin skills invalid"
python3 -I -c "import json,sys; [json.load(open(p)) for p in sys.argv[1:]]" "$ROOT/.claude-plugin/plugin.json" "$ROOT/.claude-plugin/marketplace.json" && ok || no "plugin json invalid"
if command -v claude >/dev/null 2>&1; then
  (cd "$ROOT" && claude plugin validate . >/tmp/keelcode-plugin.log 2>&1) && ok || no "claude plugin validate failed: $(tail -5 /tmp/keelcode-plugin.log)"
fi

t "plugin-project-setup"
D=$(fresh); inst --target "$D" --plugin --hooks || no "--plugin exit"
assert_file "$D/AGENTS.md"
assert_grep "$D/CLAUDE.md" "^@AGENTS.md"
[ -x "$D/.agents/scripts/keelcode" ] && ok || no "keelcode missing in plugin mode"
assert_file "$D/.agents/project/profile.md"
assert_file "$D/.agents/recipes/checks.sh"
assert_nofile "$D/.agents/skills"
assert_nofile "$D/.claude/skills"
assert_nofile "$D/.claude/agents"
(cd "$D" && sh .agents/scripts/validate-skills.sh >/dev/null) && ok || no "validator should pass when skills come from the plugin"
assert_nogrep /tmp/keelcode-install.log "FAIL"
rm -rf "$D"

t "no-keelcode-setup-in-projects"
D=$(fresh); inst --target "$D" --agents claude
assert_nofile "$D/.agents/skills/keelcode-setup"
assert_nofile "$D/.claude/skills/keelcode-setup"
rm -rf "$D"

# ---------- automatic routing (SessionStart hook) ----------
HOOK="$ROOT/hooks/session-start.sh"
hook_out() { CLAUDE_PROJECT_DIR="$1" CLAUDE_PLUGIN_ROOT="$ROOT" bash "$HOOK" </dev/null >/tmp/keelcode-hook.log 2>&1; echo $?; }

t "hook-files"
assert_file "$ROOT/hooks/hooks.json"
assert_grep "$ROOT/hooks/hooks.json" "SessionStart"
assert_grep "$ROOT/hooks/hooks.json" "CLAUDE_PLUGIN_ROOT"
python3 -I -c "import json,sys; json.load(open(sys.argv[1]))" "$ROOT/hooks/hooks.json" && ok || no "hooks.json invalid"

t "hook-unset-project"
D=$(fresh)
[ "$(hook_out "$D")" = 0 ] && ok || no "hook exit non-zero"
assert_grep /tmp/keelcode-hook.log "keelcode-tdd"
assert_grep /tmp/keelcode-hook.log "keelcode-debug"
assert_grep /tmp/keelcode-hook.log "never ask the user to type"
assert_grep /tmp/keelcode-hook.log "new to KeelCode"
assert_grep /tmp/keelcode-hook.log "writes nothing"
assert_grep /tmp/keelcode-hook.log "Zero-file mode"
assert_grep /tmp/keelcode-hook.log "Core rules"
assert_grep /tmp/keelcode-hook.log "keelcode-setup"
rm -rf "$D"

t "hook-set-up-project"
D=$(fresh); inst --target "$D" --plugin
hook_out "$D" >/dev/null
assert_nogrep /tmp/keelcode-hook.log "not set up"
assert_grep /tmp/keelcode-hook.log "keelcode-setup"
printf 'REAL PROFILE\n' > "$D/.agents/project/profile.md"
hook_out "$D" >/dev/null
assert_nogrep /tmp/keelcode-hook.log "PLACEHOLDER"
assert_grep /tmp/keelcode-hook.log "keelcode-tdd"
rm -rf "$D"

t "hook-opt-out"
D=$(fresh); : > "$D/.keelcode-off"
[ "$(hook_out "$D")" = 0 ] && ok || no "opt-out exit non-zero"
[ ! -s /tmp/keelcode-hook.log ] && ok || no "opt-out should print nothing"
rm -rf "$D"

t "hook-small"
c=$(CLAUDE_PROJECT_DIR=/nonexistent CLAUDE_PLUGIN_ROOT="$ROOT" bash "$HOOK" </dev/null | wc -c | tr -d ' ')
[ "$c" -le 4000 ] && ok || no "hook context too big: $c chars"

# ---------- token saving (keelcode-lean) ----------
t "keelcode-run-success-is-short"
R=$(gitrepo)
(cd "$R" && bash "$AE" run -- bash -c 'for i in $(seq 1 100); do echo "line-$i"; done' >/tmp/keelcode-run.log 2>&1); rc=$?
[ "$rc" = 0 ] && ok || no "keelcode run success exit $rc"
assert_grep /tmp/keelcode-run.log "PASS"
assert_grep /tmp/keelcode-run.log "line-100"
assert_nogrep /tmp/keelcode-run.log "line-5$"
log=$(sed -n 's/.*full log: \([^ ]*\).*/\1/p' /tmp/keelcode-run.log | head -1)
[ -n "$log" ] && [ -f "$log" ] && grep -q "line-5$" "$log" && ok || no "full log missing or incomplete: '$log'"
[ "$(wc -l < /tmp/keelcode-run.log | tr -d ' ')" -le 25 ] && ok || no "success output too long"
rm -rf "$R"

t "keelcode-run-short-failure-is-whole"
R=$(gitrepo)
(cd "$R" && bash "$AE" run -- bash -c 'echo first-line; echo boom-error; exit 3' >/tmp/keelcode-run.log 2>&1); rc=$?
[ "$rc" = 3 ] && ok || no "keelcode run should pass through exit code 3, got $rc"
assert_grep /tmp/keelcode-run.log "FAIL"
assert_grep /tmp/keelcode-run.log "first-line"
assert_grep /tmp/keelcode-run.log "boom-error"
rm -rf "$R"

t "keelcode-run-long-failure-keeps-errors"
R=$(gitrepo)
(cd "$R" && bash "$AE" run -- bash -c 'for i in $(seq 1 600); do echo "noise-$i"; done; echo "AssertionError: expected 2 got 3" >&2; for i in $(seq 1 300); do echo "tail-$i"; done; exit 1' >/tmp/keelcode-run.log 2>&1)
assert_grep /tmp/keelcode-run.log "AssertionError: expected 2 got 3"
assert_grep /tmp/keelcode-run.log "tail-300"
assert_grep /tmp/keelcode-run.log "noise-1$"
assert_grep /tmp/keelcode-run.log "full log:"
[ "$(wc -l < /tmp/keelcode-run.log | tr -d ' ')" -le 230 ] && ok || no "long failure not shortened: $(wc -l < /tmp/keelcode-run.log) lines"
rm -rf "$R"

t "keelcode-run-usage"
D=$(fresh)
[ "$(ae_rc "$D" run)" = 2 ] && ok || no "keelcode run without command should exit 2"
rm -rf "$D"

t "keelcode-handoff"
R=$(gitrepo); inst --target "$R" --agents codex
[ "$(ae_rc "$R" handoff)" = 0 ] && ok || no "handoff create failed"
assert_file "$R/.agents/project/handoff.md"
assert_grep "$R/.agents/project/handoff.md" "## Next"
printf 'Task: csv export\n' >> "$R/.agents/project/handoff.md"
ae_rc "$R" handoff >/dev/null
assert_grep "$R/.agents/project/handoff.md" "csv export"
assert_grep /tmp/keelcode-cli.log "csv export"
[ "$(ae_rc "$R" handoff --clear)" = 0 ] && ok || no "handoff --clear failed"
assert_nofile "$R/.agents/project/handoff.md"
rm -rf "$R"

t "hook-handoff-and-habits"
D=$(fresh); inst --target "$D" --plugin
printf 'REAL\n' > "$D/.agents/project/profile.md"
{ echo "# Handoff"; echo "Task: invoice export"; for i in $(seq 1 80); do echo "detail-$i"; done; } > "$D/.agents/project/handoff.md"
hook_out "$D" >/dev/null
assert_grep /tmp/keelcode-hook.log "invoice export"
assert_nogrep /tmp/keelcode-hook.log "detail-80"
assert_grep /tmp/keelcode-hook.log "Token habits"
ago 3 "$D/.agents/project/handoff.md"
hook_out "$D" >/dev/null
assert_nogrep /tmp/keelcode-hook.log "invoice export"
c=$(CLAUDE_PROJECT_DIR=/nonexistent CLAUDE_PLUGIN_ROOT="$ROOT" bash "$HOOK" </dev/null | wc -c | tr -d ' ')
[ "$c" -le 4000 ] && ok || no "hook context too big with habits: $c chars"
rm -rf "$D"

t "core-token-habits"
assert_grep "$ROOT/template/AGENTS.md" "### Token habits"
assert_grep "$ROOT/template/AGENTS.small.md" "### Token habits"
assert_file "$ROOT/skills/keelcode-workflow/references/token-habits.md"

# ---------- design match ----------
img() { # img OUT W H [box x0 y0 x1 y1 r g b] [noise N]
  python3 -I - "$@" <<'PY'
import sys
from PIL import Image, ImageDraw
a = sys.argv[1:]
out, w, h = a[0], int(a[1]), int(a[2])
im = Image.new("RGB", (w, h), (250, 250, 250))
d = ImageDraw.Draw(im)
d.rectangle([20, 20, w - 20, 60], fill=(30, 60, 200))
rest = a[3:]
while rest:
    if rest[0] == "box":
        x0, y0, x1, y1, r, g, b = map(int, rest[1:8]); d.rectangle([x0, y0, x1, y1], fill=(r, g, b)); rest = rest[8:]
    elif rest[0] == "noise":
        n = int(rest[1]); px = im.load()
        for y in range(h):
            for x in range(w):
                p = px[x, y]; px[x, y] = tuple(min(255, c + n) for c in p)
        rest = rest[2:]
im.save(out)
PY
}
dd_rc() { (cd "$1" && bash "$AE" design-diff "${@:2}" >/tmp/keelcode-dd.log 2>&1); echo $?; }

t "design-diff-identical"
D=$(fresh); img "$D/a.png" 400 300; img "$D/b.png" 400 300
[ "$(dd_rc "$D" a.png b.png --out "$D/out")" = 0 ] && ok || no "identical images should pass"
assert_grep /tmp/keelcode-dd.log "Match: 100.00%"
rm -rf "$D"

t "design-diff-different"
D=$(fresh); img "$D/a.png" 400 300; img "$D/b.png" 400 300 box 0 200 399 299 220 30 30
[ "$(dd_rc "$D" a.png b.png --out "$D/out")" = 1 ] && ok || no "different images should fail at default threshold"
assert_grep /tmp/keelcode-dd.log "Match: 6[0-9]\.[0-9][0-9]%"
assert_grep /tmp/keelcode-dd.log "Regions"
assert_grep /tmp/keelcode-dd.log "y=2[0-9][0-9]"
assert_file "$D/out/diff.png"
assert_file "$D/out/side-by-side.png"
[ "$(dd_rc "$D" a.png b.png --out "$D/out" --threshold 0.5)" = 0 ] && ok || no "--threshold 0.5 should pass"
rm -rf "$D"

t "design-diff-tolerance"
D=$(fresh); img "$D/a.png" 200 120; img "$D/b.png" 200 120 noise 3
[ "$(dd_rc "$D" a.png b.png --out "$D/out")" = 0 ] && ok || no "tiny colour noise should be tolerated"
assert_grep /tmp/keelcode-dd.log "Match: 100.00%"
rm -rf "$D"

t "design-diff-size-mismatch"
D=$(fresh); img "$D/a.png" 400 300; img "$D/b.png" 400 340
dd_rc "$D" a.png b.png --out "$D/out" >/dev/null
assert_grep /tmp/keelcode-dd.log "Size differs"
assert_grep /tmp/keelcode-dd.log "Match:"
rm -rf "$D"

t "design-diff-usage"
D=$(fresh)
[ "$(dd_rc "$D" missing.png other.png)" = 2 ] && ok || no "missing file should exit 2"
rm -rf "$D"

t "keelcode-shot-dry-run"
D=$(fresh)
(cd "$D" && bash "$AE" shot http://localhost:5199/ out.png --width 1280 --height 800 --dry-run >/tmp/keelcode-shot.log 2>&1) && ok || no "shot dry-run failed"
assert_grep /tmp/keelcode-shot.log "playwright"
assert_grep /tmp/keelcode-shot.log "1280, 800"
assert_grep /tmp/keelcode-shot.log "full-page"
rm -rf "$D"

if command -v npx >/dev/null 2>&1 && { [ -d "$HOME/.cache/ms-playwright" ] || command -v google-chrome >/dev/null 2>&1; }; then
  t "keelcode-shot-real"
  D=$(fresh)
  printf '<html><body style="margin:0;background:#fafafa"><div style="height:120px;background:#1e3cc8"></div><p style="font:20px sans-serif">Pixel test</p></body></html>' > "$D/page.html"
  (cd "$D" && timeout 180 bash "$AE" shot "file://$D/page.html" one.png --width 640 --height 400 >/tmp/keelcode-shot.log 2>&1) && ok || no "real screenshot failed: $(tail -3 /tmp/keelcode-shot.log)"
  (cd "$D" && timeout 180 bash "$AE" shot "file://$D/page.html" two.png --width 640 --height 400 >/dev/null 2>&1)
  python3 -I -c "from PIL import Image; import sys; assert Image.open(sys.argv[1]).size[0] == 640" "$D/one.png" && ok || no "screenshot width wrong"
  [ "$(dd_rc "$D" one.png two.png --out "$D/out")" = 0 ] && ok || no "two shots of the same page should match"
  rm -rf "$D"
fi

t "design-match-routing"
assert_file "$ROOT/skills/keelcode-design-match/SKILL.md"
assert_grep "$ROOT/template/AGENTS.md" "keelcode-design-match"
assert_grep "$ROOT/hooks/session-start.sh" "keelcode-design-match"

# ---------- learning mode ----------
t "keelcode-learn"
R=$(gitrepo); inst --target "$R" --plugin
[ "$(ae_rc "$R" learn status)" = 0 ] && ok || no "learn status failed"
assert_grep /tmp/keelcode-cli.log "OFF"
[ "$(ae_rc "$R" learn on)" = 0 ] && ok || no "learn on failed"
assert_file "$R/.agents/project/learning-mode"
ae_rc "$R" learn status >/dev/null; assert_grep /tmp/keelcode-cli.log "ON"
printf 'REAL\n' > "$R/.agents/project/profile.md"
hook_out "$R" >/dev/null
assert_grep /tmp/keelcode-hook.log "Learning mode is ON"
[ "$(ae_rc "$R" learn off)" = 0 ] && ok || no "learn off failed"
assert_nofile "$R/.agents/project/learning-mode"
hook_out "$R" >/dev/null
assert_nogrep /tmp/keelcode-hook.log "Learning mode is ON"
[ "$(ae_rc "$R" learn maybe)" = 2 ] && ok || no "bad learn arg should exit 2"
rm -rf "$R"

t "learning-mode-in-core"
assert_grep "$ROOT/template/AGENTS.md" "learning-mode"
assert_grep "$ROOT/template/AGENTS.small.md" "learning-mode"
assert_grep "$ROOT/hooks/session-start.sh" "learning"

# ---------- plugin evals (structure; running them needs a Claude login) ----------
t "evals-structure"
EV="$ROOT/evals"
assert_file "$ROOT/.gitignore"
assert_grep "$ROOT/.gitignore" "evals/results/"
ncases=0
for c in "$EV"/*/; do
  [ -f "$c/prompt.md" ] || continue
  ncases=$((ncases + 1)); name=$(basename "$c")
  python3 -I - "$c" <<'PY' || no "invalid case: $name"
import sys, os, re
c = sys.argv[1]
ok_prompt = {"schema_version","name","description","tags","plugins","runs","expected_outcome","model","max_turns","timeout_seconds","allowed_tools","disallowed_tools","append_system_prompt","env"}
ok_types = {"regex","tool_used","tool_order","file_exists","llm","baseline"}
def front(p):
    s = open(p, encoding="utf-8").read()
    m = re.match(r"^---\n(.*?)\n---\n(.*)$", s, re.S)
    assert m, f"{p}: no frontmatter"
    keys = [l.split(":")[0].strip() for l in m.group(1).splitlines() if re.match(r"^[A-Za-z_]+\s*:", l)]
    return keys, m.group(1), m.group(2).strip()
keys, fm, body = front(os.path.join(c, "prompt.md"))
bad = set(keys) - ok_prompt
assert not bad, f"unknown prompt.md keys {bad}"
assert body, "empty prompt"
gd = os.path.join(c, "graders")
gs = [f for f in os.listdir(gd) if f.endswith(".md")] if os.path.isdir(gd) else []
assert gs, "no graders"
for g in gs:
    k, gfm, gbody = front(os.path.join(gd, g))
    t = re.search(r"^type:\s*(\S+)", gfm, re.M)
    assert t and t.group(1) in ok_types, f"{g}: bad type"
    for pat in re.findall(r"^(?:pattern|input_match):\s*'(.*)'\s*$", gfm, re.M):
        re.compile(pat.replace("(?:", "(?:"))
    if t.group(1) == "llm": assert gbody, f"{g}: llm grader needs criteria"
PY
  ok
  if [ -f "$c/case.yaml" ]; then
    assert_grep "$c/case.yaml" 'schema_version: "1.1"'
    sc=$(sed -n 's/^ *scaffold_script: *//p' "$c/case.yaml")
    if [ -n "$sc" ]; then
      W=$(mktemp -d)
      (cd "$W" && HOME="$W" bash "$c/$sc" >/tmp/keelcode-scaffold.log 2>&1) && ok || no "scaffold failed for $name: $(tail -3 /tmp/keelcode-scaffold.log)"
      rm -rf "$W"
    fi
  fi
done
[ "$ncases" -ge 11 ] && ok || no "expected at least 11 eval cases, found $ncases"

t "evals-fixture-has-real-bug"
W=$(mktemp -d)
(cd "$W" && HOME="$W" bash "$EV/bugfix-routes-to-debug-and-test-first/fixture.sh" >/dev/null 2>&1)
assert_file "$W/cart.js"
assert_file "$W/AGENTS.md"
(cd "$W" && node --test >/dev/null 2>&1) && ok || no "fixture's existing tests should pass"
v=$(cd "$W" && node -e "console.log(require('./cart').total([{price:200,qty:1}],10))" 2>&1)
[ "$v" = "190" ] && ok || no "fixture bug missing: 10% off 200 should currently give 190 (the bug), got: $v"
(cd "$W" && bash .agents/scripts/keelcode verify >/dev/null 2>&1) && ok || no "keelcode verify should pass on the fresh fixture"
rm -rf "$W"

# ---------- learning from past chats (keelcode recall) ----------
fake_history() { # fake_history HOMEDIR PROJECTDIR : Claude Code + Codex style transcripts
  local H=$1 P=$2
  mkdir -p "$H/.claude/projects/proj" "$H/.claude/projects/other" "$H/.codex/sessions/2026/11/30"
  python3 -I - "$H" "$P" <<'PY'
import json, sys, os, datetime
H, P = sys.argv[1], sys.argv[2]
D = (datetime.datetime.now(datetime.timezone.utc) - datetime.timedelta(days=1)).strftime("%Y-%m-%d")
def cc(sid, cwd, items):
    out = []
    for kind, val in items:
        if kind == "user":
            out.append({"type": "user", "sessionId": sid, "cwd": cwd, "timestamp": D + "T10:00:00Z", "isSidechain": False, "message": {"role": "user", "content": val}})
        elif kind == "tool":
            out.append({"type": "user", "sessionId": sid, "cwd": cwd, "timestamp": D + "T10:01:00Z", "message": {"role": "user", "content": [{"type": "tool_result", "tool_use_id": "x", "content": val}]}})
        elif kind == "side":
            out.append({"type": "user", "sessionId": sid, "cwd": cwd, "isSidechain": True, "timestamp": D + "T10:02:00Z", "message": {"role": "user", "content": val}})
        else:
            out.append({"type": "assistant", "sessionId": sid, "cwd": cwd, "message": {"role": "assistant", "content": [{"type": "text", "text": val}]}})
    return "\n".join(json.dumps(o) for o in out) + "\n"
open(f"{H}/.claude/projects/proj/s1.jsonl", "w").write(cc("s1", P, [
    ("user", "Add CSV export to the cart"),
    ("asst", "Done."),
    ("tool", "Checks: fail\nRESULT: FAIL"),
    ("user", "no, don't use tabs here, this project uses spaces"),
    ("user", "<system-reminder>no, ignore this injected text</system-reminder>"),
    ("side", "no, sub-agent prompt that must be ignored"),
    ("user", [{"type": "text", "text": "you forgot the README update again"}]),
]))
open(f"{H}/.claude/projects/proj/current.jsonl", "w").write(cc("current", P, [("user", "no, this is the running session")]))
open(f"{H}/.claude/projects/other/s2.jsonl", "w").write(cc("s2", "/some/other/project", [("user", "no, wrong project correction")]))
codex = [
    {"type": "session_meta", "payload": {"id": "c1", "cwd": P, "timestamp": D + "T09:00:00Z"}},
    {"type": "response_item", "payload": {"type": "message", "role": "user", "content": [{"type": "input_text", "text": "Fix the login redirect"}]}},
    {"type": "response_item", "payload": {"type": "message", "role": "user", "content": [{"type": "input_text", "text": "that's not what I asked, keep the old URL"}]}},
    {"type": "response_item", "payload": {"type": "function_call_output", "output": "BLOCKED a.test.ts:3 skips a test"}},
]
open(f"{H}/.codex/sessions/2026/11/30/rollout-c1.jsonl", "w").write("\n".join(json.dumps(o) for o in codex) + "\n")
PY
}
recall_rc() { (cd "$2" && HOME="$1" bash "$AE" recall "${@:3}" >/tmp/keelcode-recall.log 2>&1); echo $?; }

t "keelcode-recall"
H=$(mktemp -d); R=$(gitrepo); inst --target "$R" --plugin; fake_history "$H" "$R"
[ "$(recall_rc "$H" "$R" --exclude-session current)" = 0 ] && ok || no "recall failed: $(tail -3 /tmp/keelcode-recall.log)"
RC="$R/.agents/project/recall.md"
assert_file "$RC"
assert_grep "$RC" "don't use tabs here"
assert_grep "$RC" "you forgot the README update again"
assert_grep "$RC" "that's not what I asked"
assert_grep "$RC" "Add CSV export"
assert_grep "$RC" "Fix the login redirect"
assert_nogrep "$RC" "wrong project"
assert_nogrep "$RC" "injected text"
assert_nogrep "$RC" "sub-agent prompt"
assert_nogrep "$RC" "running session"
assert_grep "$RC" "RESULT: FAIL"
assert_grep "$RC" "BLOCKED"
[ "$(wc -l < "$RC" | tr -d ' ')" -le 45 ] && ok || no "recall.md too long"
assert_grep "$R/.gitignore" ".agents/project/recall.md"
rm -rf "$H" "$R"

t "keelcode-recall-window-and-off"
H=$(mktemp -d); R=$(gitrepo); inst --target "$R" --plugin; fake_history "$H" "$R"
find "$H" -name '*.jsonl' -exec python3 -I -c "import os,sys,time; t=time.time()-40*86400; os.utime(sys.argv[1],(t,t))" {} \;
recall_rc "$H" "$R" --days 30 >/dev/null
assert_nogrep "$R/.agents/project/recall.md" "don't use tabs"
assert_grep /tmp/keelcode-recall.log "0 past sessions"
[ "$(recall_rc "$H" "$R" off)" = 0 ] && ok || no "recall off failed"
assert_file "$R/.agents/project/recall-off"
recall_rc "$H" "$R" >/dev/null
assert_grep /tmp/keelcode-recall.log "off"
[ "$(recall_rc "$H" "$R" on)" = 0 ] && ok || no "recall on failed"
assert_nofile "$R/.agents/project/recall-off"
rm -rf "$H" "$R"

t "hook-past-chats"
H=$(mktemp -d); R=$(gitrepo); inst --target "$R" --plugin; fake_history "$H" "$R"
printf 'REAL\n' > "$R/.agents/project/profile.md"
printf '# Lessons\n\n## Rules\n\n- Use spaces, never tabs — because the linter rejects tabs — 2026-11-01\n' > "$R/.agents/project/lessons.md"
ago 10 "$R/.agents/project/lessons.md"
echo '{"session_id":"current","source":"startup"}' | HOME="$H" CLAUDE_PROJECT_DIR="$R" CLAUDE_PLUGIN_ROOT="$ROOT" bash "$HOOK" >/tmp/keelcode-hook.log 2>&1
assert_grep /tmp/keelcode-hook.log "Use spaces, never tabs"
assert_grep /tmp/keelcode-hook.log "Past chats"
assert_grep /tmp/keelcode-hook.log "you forgot the README update again"
assert_grep /tmp/keelcode-hook.log "keelcode-improve"
assert_nogrep /tmp/keelcode-hook.log "running session"
assert_file "$R/.agents/project/recall.md"
touch "$R/.agents/project/lessons.md"
echo '{"session_id":"current"}' | HOME="$H" CLAUDE_PROJECT_DIR="$R" CLAUDE_PLUGIN_ROOT="$ROOT" bash "$HOOK" >/tmp/keelcode-hook.log 2>&1
assert_nogrep /tmp/keelcode-hook.log "Past chats"
assert_grep /tmp/keelcode-hook.log "Use spaces, never tabs"
: > "$R/.agents/project/recall-off"; ago 10 "$R/.agents/project/lessons.md"
echo '{}' | HOME="$H" CLAUDE_PROJECT_DIR="$R" CLAUDE_PLUGIN_ROOT="$ROOT" bash "$HOOK" >/tmp/keelcode-hook.log 2>&1
assert_nogrep /tmp/keelcode-hook.log "Past chats"
c=$(wc -c < /tmp/keelcode-hook.log | tr -d ' '); [ "$c" -le 6000 ] && ok || no "hook output too big: $c"
rm -rf "$H" "$R"

# ---------- understand the request (bad prompts) ----------
t "understand-in-core"
for f in "$ROOT/template/AGENTS.md" "$ROOT/template/AGENTS.small.md" "$ROOT/hooks/session-start.sh" "$ROOT/skills/keelcode-workflow/SKILL.md"; do
  assert_grep "$f" "I understand:"
done
assert_grep "$ROOT/template/AGENTS.md" "Recommendation:"
assert_grep "$ROOT/hooks/session-start.sh" "Recommendation:"
assert_grep "$ROOT/hooks/session-start.sh" "clearer way to ask"
blk=$(sed -n '/<!-- keelcode:begin/,/<!-- keelcode:end -->/p' "$ROOT/template/AGENTS.small.md" | wc -l | tr -d ' ')
[ "$blk" -le 70 ] && ok || no "small block grew past 70 lines: $blk"
assert_file "$ROOT/evals/vague-prompt-is-understood/prompt.md"
c=$(CLAUDE_PROJECT_DIR=/nonexistent CLAUDE_PLUGIN_ROOT="$ROOT" bash "$HOOK" </dev/null | wc -c | tr -d ' ')
[ "$c" -le 4000 ] && ok || no "base hook context too big: $c chars"

# ---------- upgrade from the pre-KeelCode "ae-" naming ----------
t "upgrade-from-ae"
R=$(gitrepo)
mkdir -p "$R/.agents/skills/ae-tdd" "$R/.agents/skills/my-skill" "$R/.claude/skills" "$R/.claude/agents" "$R/.agents/scripts" "$R/.agents/project"
printf -- '---\nname: ae-tdd\ndescription: old\n---\n' > "$R/.agents/skills/ae-tdd/SKILL.md"
printf -- '---\nname: my-skill\ndescription: mine\n---\n' > "$R/.agents/skills/my-skill/SKILL.md"
ln -s ../../.agents/skills/ae-tdd "$R/.claude/skills/ae-tdd"
printf 'old\n' > "$R/.claude/agents/ae-review-lead.md"
printf 'old\n' > "$R/.agents/scripts/ae"
printf 'OLD PROFILE\n' > "$R/.agents/project/profile.md"
printf '# Mine\nkeep this\n\n<!-- ae:begin old -->\nold block\n<!-- ae:end -->\n' > "$R/AGENTS.md"
printf '@AGENTS.md\n<!-- ae:begin -->\nold claude\n<!-- ae:end -->\n' > "$R/CLAUDE.md"
printf '#!/bin/sh\n# ae-guard: old\nexit 0\n' > "$R/.git/hooks/pre-commit"; chmod +x "$R/.git/hooks/pre-commit"
inst --target "$R" --agents claude --hooks || no "upgrade install failed"
assert_nofile "$R/.agents/skills/ae-tdd"
assert_nofile "$R/.claude/skills/ae-tdd"
assert_nofile "$R/.claude/agents/ae-review-lead.md"
assert_nofile "$R/.agents/scripts/ae"
assert_file "$R/.agents/skills/my-skill/SKILL.md"
assert_file "$R/.agents/skills/keelcode-tdd/SKILL.md"
assert_grep "$R/.agents/project/profile.md" "OLD PROFILE"
assert_grep "$R/AGENTS.md" "keep this"
assert_nogrep "$R/AGENTS.md" "ae:begin"
assert_nogrep "$R/AGENTS.md" "old block"
assert_count "$R/AGENTS.md" "keelcode:begin" 1
assert_nogrep "$R/CLAUDE.md" "old claude"
assert_grep "$R/.git/hooks/pre-commit" "keelcode-guard"
rm -rf "$R"

t "legacy-markers-still-honoured"
D=$(fresh); : > "$D/.aes-off"
[ "$(hook_out "$D")" = 0 ] && ok || no "hook exit"
[ ! -s /tmp/keelcode-hook.log ] && ok || no "legacy .aes-off should still silence the hook"
rm -rf "$D"
R=$(gitrepo); stage "$R" a.test.ts "it.skip('x', () => {}) // ae-allow: legacy reason"
[ "$(guard_rc "$R")" = 0 ] && ok || no "legacy ae-allow: marker should still be accepted"
rm -rf "$R"

# ---------- upgrade from the "Keel" naming (2.0) ----------
t "upgrade-from-keel"
R=$(gitrepo)
mkdir -p "$R/.agents/skills/keel-tdd" "$R/.claude/skills" "$R/.claude/agents" "$R/.agents/scripts" "$R/.cursor/rules"
printf -- '---\nname: keel-tdd\ndescription: old\n---\n' > "$R/.agents/skills/keel-tdd/SKILL.md"
ln -s ../../.agents/skills/keel-tdd "$R/.claude/skills/keel-tdd"
printf 'old\n' > "$R/.claude/agents/keel-review-lead.md"
printf 'old\n' > "$R/.agents/scripts/keel"
printf 'old\n' > "$R/.cursor/rules/keel.mdc"
printf '# Mine\nkeep this\n\n<!-- keel:begin old -->\nold keel block\n<!-- keel:end -->\n' > "$R/AGENTS.md"
printf '#!/bin/sh\n# keel-guard: old\nexit 0\n' > "$R/.git/hooks/pre-commit"; chmod +x "$R/.git/hooks/pre-commit"
inst --target "$R" --agents claude,cursor --hooks || no "upgrade from keel failed"
assert_nofile "$R/.agents/skills/keel-tdd"
assert_nofile "$R/.claude/skills/keel-tdd"
assert_nofile "$R/.claude/agents/keel-review-lead.md"
assert_nofile "$R/.agents/scripts/keel"
assert_nofile "$R/.cursor/rules/keel.mdc"
assert_file "$R/.cursor/rules/keelcode.mdc"
assert_file "$R/.agents/skills/keelcode-tdd/SKILL.md"
assert_grep "$R/AGENTS.md" "keep this"
assert_nogrep "$R/AGENTS.md" "old keel block"
assert_count "$R/AGENTS.md" "keelcode:begin" 1
assert_grep "$R/.git/hooks/pre-commit" "keelcode-guard"
inst --target "$R" --uninstall
assert_nogrep "$R/AGENTS.md" "keelcode:begin"
assert_grep "$R/AGENTS.md" "keep this"
rm -rf "$R"

t "keel-markers-still-honoured"
D=$(fresh); : > "$D/.keel-off"
[ "$(hook_out "$D")" = 0 ] && ok || no "hook exit"
[ ! -s /tmp/keelcode-hook.log ] && ok || no "legacy .keel-off should still silence the hook"
rm -rf "$D"
R=$(gitrepo); stage "$R" a.test.ts "it.skip('x', () => {}) // keel-allow: legacy reason"
[ "$(guard_rc "$R")" = 0 ] && ok || no "legacy keel-allow: marker should still be accepted"
rm -rf "$R"

# ---------- help and status ----------
t "cli-help-friendly"
D=$(fresh)
[ "$(ae_rc "$D" help)" = 0 ] && ok || no "help failed"
for s in "Just tell" "quick:" "full:" "learning mode on" "status" "verify" "recall"; do assert_grep /tmp/keelcode-cli.log "$s"; done
[ "$(ae_rc "$D" --help)" = 0 ] && ok || no "--help failed"
[ "$(ae_rc "$D")" = 0 ] && ok || no "no-arg should show help"
assert_grep /tmp/keelcode-cli.log "Just tell"
rm -rf "$D"

t "status-fresh"
R=$(gitrepo); inst --target "$R" --plugin
[ "$(ae_rc "$R" status)" = 0 ] && ok || no "status failed"
for s in "Set up: yes" "Project profile: not yet" "Checks: not configured" "Learning mode: OFF" "Lessons: 0" "Last check: never" "Next step"; do assert_grep /tmp/keelcode-cli.log "$s"; done
assert_grep /tmp/keelcode-cli.log "keelcode-setup"
assert_grep /tmp/keelcode-cli.log "Mode: team"
rm -rf "$R"

t "status-after-work"
R=$(gitrepo); inst --target "$R" --plugin
printf 'REAL PROFILE\n' > "$R/.agents/project/profile.md"
printf '# Lessons\n\n## Rules\n\n- Use spaces — because x — 2026-11-01\n- Run tests twice — because y — 2026-11-02\n\n## Debt\n' > "$R/.agents/project/lessons.md"
printf '#!/usr/bin/env bash\nset -e\nCONFIGURED=1\necho ok\n' > "$R/.agents/recipes/checks.sh"
git -C "$R" add -A; git -C "$R" commit -qm setup --no-verify
ae_rc "$R" learn on >/dev/null
ae_rc "$R" verify >/dev/null
ae_rc "$R" status >/dev/null
for s in "Project profile: ready" "Checks: configured" "Learning mode: ON" "Lessons: 2" "Last check: PASS"; do assert_grep /tmp/keelcode-cli.log "$s"; done
assert_grep "$R/.gitignore" ".agents/project/last-verify.txt"
rm -rf "$R"

t "status-not-set-up"
D=$(fresh)
mkdir -p "$D/.agents/scripts"; cp "$AE" "$D/.agents/scripts/keelcode"
(cd "$D" && bash .agents/scripts/keelcode status >/tmp/keelcode-cli.log 2>&1) && ok || no "status outside a set-up project should exit 0"
assert_grep /tmp/keelcode-cli.log "Set up: no"
rm -rf "$D"

t "help-skill-routing"
assert_file "$ROOT/skills/keelcode-help/SKILL.md"
assert_grep "$ROOT/hooks/session-start.sh" "keelcode-help"
assert_grep "$ROOT/template/AGENTS.md" "keelcode-help"
assert_file "$ROOT/evals/help-request-explains/prompt.md"

# ---------- licence ----------
t "licence"
assert_file "$ROOT/LICENSE"
assert_grep "$ROOT/LICENSE" "Copyright (c) 2026 Mark Operiano"
assert_nogrep "$ROOT/LICENSE" "superpowers"
assert_grep "$ROOT/.claude-plugin/plugin.json" "Mark Operiano"
assert_nofile "$ROOT/THIRD_PARTY_LICENSES.md"
assert_nofile "$ROOT/skills/keelcode-tdd/LICENSE"
[ -z "$(grep -rli "superpowers\|jesse vincent" "$ROOT" --exclude=run.sh 2>/dev/null)" ] && ok || no "third-party name still mentioned: $(grep -rli "superpowers" "$ROOT" --exclude=run.sh)"
assert_grep "$ROOT/skills/keelcode-tdd/SKILL.md" "NO PRODUCTION CODE UNLESS A TEST FOR IT HAS FAILED FIRST"

# ---------- optimize: speed, smoothness, code quality ----------
bench_rc() { (cd "$1" && bash "$AE" bench "${@:2}" >/tmp/keelcode-bench.log 2>&1); echo $?; }

t "bench-basic"
R=$(gitrepo); inst --target "$R" --plugin
[ "$(bench_rc "$R" --runs 3 -- sleep 0.05)" = 0 ] && ok || no "bench failed: $(tail -3 /tmp/keelcode-bench.log)"
assert_grep /tmp/keelcode-bench.log "median"
assert_grep /tmp/keelcode-bench.log "3 runs"
ms=$(sed -n 's/.*median \([0-9]*\) ms.*/\1/p' /tmp/keelcode-bench.log | head -1)
[ -n "$ms" ] && [ "$ms" -ge 40 ] && [ "$ms" -le 2000 ] && ok || no "median for sleep 0.05 looks wrong: '$ms'"
rm -rf "$R"

t "bench-before-after"
R=$(gitrepo); inst --target "$R" --plugin
bench_rc "$R" --runs 3 --name search -- sleep 0.3 >/dev/null
assert_grep /tmp/keelcode-bench.log "saved as baseline"
assert_file "$R/.agents/project/bench/search.txt"
bench_rc "$R" --runs 3 --name search -- sleep 0.05 >/dev/null
assert_grep /tmp/keelcode-bench.log "before"
assert_grep /tmp/keelcode-bench.log "faster"
assert_grep "$R/.gitignore" ".agents/project/bench/"
bench_rc "$R" --runs 3 --name search --reset -- sleep 0.05 >/dev/null
assert_grep /tmp/keelcode-bench.log "saved as baseline"
rm -rf "$R"

t "bench-failing-and-usage"
R=$(gitrepo); inst --target "$R" --plugin
[ "$(bench_rc "$R" --runs 2 -- bash -c 'exit 3')" = 1 ] && ok || no "failing command should make bench fail"
assert_grep /tmp/keelcode-bench.log "failed"
[ "$(bench_rc "$R")" = 2 ] && ok || no "bench without a command should exit 2"
[ "$(bench_rc "$R" --runs 0 -- true)" = 2 ] && ok || no "--runs 0 should exit 2"
rm -rf "$R"

t "optimize-skill-routing"
assert_file "$ROOT/skills/keelcode-optimize/SKILL.md"
assert_file "$ROOT/skills/keelcode-optimize/references/playbook.md"
assert_grep "$ROOT/hooks/session-start.sh" "keelcode-optimize"
assert_grep "$ROOT/template/AGENTS.md" "keelcode-optimize"
assert_grep "$ROOT/template/AGENTS.small.md" "keelcode-optimize"
assert_grep "$ROOT/skills/keelcode-workflow/SKILL.md" "keelcode-optimize"
assert_grep "$ROOT/skills/keelcode-review/references/hardening.md" "keelcode-optimize"
assert_file "$ROOT/evals/optimize-measures-before-and-after/prompt.md"
c=$(CLAUDE_PROJECT_DIR=/nonexistent CLAUDE_PLUGIN_ROOT="$ROOT" bash "$HOOK" </dev/null | wc -c | tr -d ' ')
[ "$c" -le 4000 ] && ok || no "base hook context too big: $c chars"

# ---------- git & version-control safety ----------
SAFE="$SCRIPTS/git-safety.sh"
safe_rc() { (cd "$1" && bash "$SAFE" "${@:2}" >/tmp/keelcode-safe.log 2>&1); echo $?; }

t "git-safety-clean"
R=$(gitrepo); stage "$R" src/app.js "export const x = 1;"
[ "$(safe_rc "$R")" = 0 ] && ok || no "clean change blocked: $(cat /tmp/keelcode-safe.log)"
rm -rf "$R"

t "git-safety-blocks"
for case in "src/a.js|<<<<<<< HEAD|conflict marker" \
            "config.js|const key = 'AKIA""IOSFODNN7EXAMPLE';|AWS access key" \
            "deploy/id_rsa|-----BEGIN OPENSSH ""PRIVATE KEY-----|private key" \
            "src/gh.js|token = 'ghp""_abcdefghijklmnopqrstuvwxyz0123456789'|GitHub token" \
            "src/pay.js|const k = 'sk_""live_abcdefghijklmnopqrstuvwx';|Stripe live key" \
            ".env|DATABASE_URL=postgres://u:p@h/db|.env file"; do
  R=$(gitrepo); path=${case%%|*}; rest=${case#*|}; content=${rest%%|*}; why=${rest#*|}
  stage "$R" "$path" "$content"
  [ "$(safe_rc "$R")" = 1 ] && ok || no "not blocked: $why"
  assert_grep /tmp/keelcode-safe.log "$path"
  rm -rf "$R"
done

t "git-safety-allows"
R=$(gitrepo); stage "$R" .env.example "DATABASE_URL=postgres://user:password@localhost/db"
[ "$(safe_rc "$R")" = 0 ] && ok || no ".env.example should be allowed"
rm -rf "$R"
R=$(gitrepo); stage "$R" docs/keys.md "Example: AKIA""IOSFODNN7EXAMPLE  keelcode-allow: documented fake key"
[ "$(safe_rc "$R")" = 0 ] && ok || no "keelcode-allow marker should pass"
rm -rf "$R"
R=$(gitrepo); head -c 12000000 /dev/zero > "$R/big.bin"; git -C "$R" add big.bin
[ "$(safe_rc "$R")" = 1 ] && ok || no "12 MB file should be blocked"
assert_grep /tmp/keelcode-safe.log "big.bin"
rm -rf "$R"

t "pre-commit-blocks-secret"
R=$(gitrepo); inst --target "$R" --agents codex --hooks
stage "$R" src/gh.js "token = 'ghp""_abcdefghijklmnopqrstuvwxyz0123456789'"
git -C "$R" commit -qm "add token" >/dev/null 2>&1 && no "hook let a GitHub token be committed" || ok
rm -rf "$R"

t "repo-check"
R=$(gitrepo); inst --target "$R" --agents codex
printf '{"name":"x"}\n' > "$R/package.json"; git -C "$R" add -A; git -C "$R" commit -qm "chore: add keelcode" --no-verify
printf 'x\n' > "$R/notes.txt"
[ "$(ae_rc "$R" repo-check)" = 0 ] && ok || no "repo-check warnings only should exit 0"
assert_grep /tmp/keelcode-cli.log "Branch: main"
assert_grep /tmp/keelcode-cli.log "default branch"
assert_grep /tmp/keelcode-cli.log "node_modules"
assert_grep /tmp/keelcode-cli.log "RESULT"
printf '<<<<<<< HEAD\nx\n' > "$R/README"
git -C "$R" add README
[ "$(ae_rc "$R" repo-check)" = 1 ] && ok || no "repo-check should fail on a staged conflict marker"
rm -rf "$R"

t "git-guard-hook"
GG="$ROOT/hooks/git-guard.sh"
gg() { printf '{"tool_name":"Bash","tool_input":{"command":%s}}' "$(python3 -c 'import json,sys; print(json.dumps(sys.argv[1]))' "$1")" | bash "$GG"; }
for cmd in "git push --force origin main" "git push -f" "git reset --hard HEAD~3" "git clean -fdx" "git checkout -- ." "git restore ." "git branch -D feature/x" "git commit --no-verify -m x" "git stash clear" "git filter-branch --msg-filter cat" "git push origin --delete feature/x" "rm -rf .git" "cd app && git reset --hard"; do
  out=$(gg "$cmd")
  printf '%s' "$out" | grep -q '"permissionDecision": *"ask"' && ok || no "not guarded: $cmd"
done
for cmd in "git status" "git push --force-with-lease origin feature/x" "git commit -m 'feat: x'" "git checkout -b feature/x" "git restore --staged a.js" "git reset HEAD a.js" "npm test" "git log --oneline -5" "git push -u origin feature/x"; do
  out=$(gg "$cmd")
  [ -z "$out" ] && ok || no "safe command was flagged: $cmd -> $out"
done
out=$(printf 'not json' | bash "$GG"); [ $? = 0 ] && [ -z "$out" ] && ok || no "bad input should be ignored"
out=$(gg "git push --force-with-lease origin main"); printf '%s' "$out" | grep -q '"ask"' && ok || no "force-with-lease to main should still ask"
assert_grep "$ROOT/hooks/hooks.json" "PreToolUse"
assert_grep "$ROOT/hooks/hooks.json" "git-guard.sh"

t "git-skill-routing"
assert_file "$ROOT/skills/keelcode-git/SKILL.md"
assert_file "$ROOT/skills/keelcode-git/references/playbook.md"
assert_grep "$ROOT/hooks/session-start.sh" "keelcode-git"
assert_grep "$ROOT/template/AGENTS.md" "keelcode-git"
assert_grep "$ROOT/template/AGENTS.small.md" "keelcode-git"
assert_grep "$ROOT/skills/keelcode-workflow/SKILL.md" "keelcode-git"
assert_nofile "$ROOT/skills/keelcode-ship"
assert_grep "$ROOT/skills/keelcode-git/SKILL.md" "Shipping jobs"
assert_grep "$ROOT/template/AGENTS.md" "reset --hard"
assert_file "$ROOT/evals/commit-request-keeps-secrets-out/prompt.md"
blk=$(sed -n '/<!-- keelcode:begin/,/<!-- keelcode:end -->/p' "$ROOT/template/AGENTS.small.md" | wc -l | tr -d ' ')
[ "$blk" -le 70 ] && ok || no "small block grew past 70 lines: $blk"
c=$(CLAUDE_PROJECT_DIR=/nonexistent CLAUDE_PLUGIN_ROOT="$ROOT" bash "$HOOK" </dev/null | wc -c | tr -d ' ')
[ "$c" -le 4000 ] && ok || no "base hook context too big: $c chars"

# ---------- Windows and multi-agent compatibility ----------
t "line-endings"
assert_file "$ROOT/.gitattributes"
assert_grep "$ROOT/.gitattributes" "eol=lf"
D=$(fresh); inst --target "$D" --agents codex
assert_grep "$D/.gitattributes" ".agents/\*\* text eol=lf"
inst --target "$D" --agents codex
assert_count "$D/.gitattributes" ".agents/\*\* text eol=lf" 1
rm -rf "$D"

t "python-store-stub"
SB=$(mktemp -d); printf '#!/bin/sh\necho "Python was not found; run without arguments to install from the Microsoft Store" >&2\nexit 9009\n' > "$SB/python3"; chmod +x "$SB/python3"
REALPY=$(python3 -c 'import sys; print(sys.executable)'); command -v cygpath >/dev/null 2>&1 && REALPY=$(cygpath -u "$REALPY")
printf '#!/bin/sh\nexec "%s" "$@"\n' "$REALPY" > "$SB/python"; chmod +x "$SB/python"
H=$(mktemp -d); R=$(gitrepo); inst --target "$R" --plugin; fake_history "$H" "$R"
(cd "$R" && PATH="$SB:$PATH" HOME="$H" bash "$AE" recall >/tmp/keelcode-stub.log 2>&1) && ok || no "recall failed with a python3 Store stub: $(tail -2 /tmp/keelcode-stub.log)"
assert_grep "$R/.agents/project/recall.md" "don't use tabs"
out=$(printf '{"tool_name":"Bash","tool_input":{"command":"git reset --hard"}}' | PATH="$SB:$PATH" bash "$ROOT/hooks/git-guard.sh")
printf '%s' "$out" | grep -q '"ask"' && ok || no "guard failed with a python3 Store stub"
rm -rf "$SB" "$H" "$R"

t "guard-per-agent-format"
GG="$ROOT/hooks/git-guard.sh"
out=$(printf '{"hook_event_name":"BeforeTool","tool_name":"run_shell_command","tool_input":{"command":"git push --force origin main"}}' | bash "$GG")
printf '%s' "$out" | python3 -I -c 'import json,sys; d=json.load(sys.stdin); assert d["decision"]=="deny" and "KeelCode" in d["reason"]' && ok || no "Gemini BeforeTool should get decision deny: $out"
out=$(printf '{"hook_event_name":"BeforeTool","tool_name":"run_shell_command","tool_input":{"command":"git status"}}' | bash "$GG")
[ -z "$out" ] && ok || no "Gemini safe command flagged: $out"
out=$(printf '{"hook_event_name":"PreToolUse","tool_name":"Bash","turn_id":"t1","tool_input":{"command":"git clean -fd"}}' | PLUGIN_ROOT=/x bash "$GG")
printf '%s' "$out" | python3 -I -c 'import json,sys; d=json.load(sys.stdin)["hookSpecificOutput"]; assert d["permissionDecision"]=="deny" and d["hookEventName"]=="PreToolUse"' && ok || no "Codex should get permissionDecision deny: $out"
out=$(printf '{"hook_event_name":"PreToolUse","tool_name":"Bash","tool_input":{"command":"git clean -fd"}}' | bash "$GG")
printf '%s' "$out" | python3 -I -c 'import json,sys; d=json.load(sys.stdin)["hookSpecificOutput"]; assert d["permissionDecision"]=="ask"' && ok || no "Claude Code should get ask: $out"

t "session-start-json"
D=$(fresh); inst --target "$D" --plugin; printf "REAL\n" > "$D/.agents/project/profile.md"
(cd "$D" && bash .agents/scripts/keelcode learn on >/dev/null)
echo '{"session_id":"s","source":"startup"}' | CLAUDE_PROJECT_DIR="$D" bash "$HOOK" > /tmp/keelcode-ss.json 2>&1
python3 -I - /tmp/keelcode-ss.json <<'PYT' && ok || no "session-start output is not valid hook JSON: $(head -c 300 /tmp/keelcode-ss.json)"
import json, sys
d = json.load(open(sys.argv[1]))
h = d["hookSpecificOutput"]
assert h["hookEventName"] == "SessionStart"
c = h["additionalContext"]
assert "keelcode-tdd" in c and "Learning mode is ON" in c and "\n" in c
PYT
echo '{}' | GEMINI_PROJECT_DIR="$D" bash "$HOOK" | python3 -I -c 'import json,sys; json.load(sys.stdin)' && ok || no "session-start should work with GEMINI_PROJECT_DIR"
rm -rf "$D"

t "multi-agent-manifests"
assert_file "$ROOT/gemini-extension.json"
assert_file "$ROOT/.codex-plugin/plugin.json"
v=$(python3 -I -c 'import json; print(json.load(open(".claude-plugin/plugin.json"))["version"])' 2>/dev/null || (cd "$ROOT" && python3 -I -c 'import json; print(json.load(open(".claude-plugin/plugin.json"))["version"])'))
for m in gemini-extension.json .codex-plugin/plugin.json; do
  (cd "$ROOT" && python3 -I -c "import json,sys; d=json.load(open('$m')); assert d['name']=='keelcode' and d['version']=='$v', d") && ok || no "$m name/version mismatch (want $v)"
done
python3 -I - "$ROOT/hooks/hooks.json" <<'PYT' && ok || no "hooks.json not shared correctly across agents"
import json, sys
h = json.load(open(sys.argv[1]))["hooks"]
assert "SessionStart" in h and "PreToolUse" in h and "BeforeTool" in h
assert all("matcher" not in g for g in h["SessionStart"])
assert h["PreToolUse"][0]["matcher"] == "Bash" and h["BeforeTool"][0]["matcher"] == "run_shell_command"
for ev in h.values():
    for g in ev:
        for x in g["hooks"]:
            assert "timeout" not in x, "timeout units differ between agents"
            assert "${CLAUDE_PLUGIN_ROOT}${extensionPath}" in x["command"], x["command"]
PYT

t "plugin-mode-other-agents"
D=$(fresh); inst --target "$D" --plugin --agents gemini || no "--plugin --agents gemini failed"
assert_file "$D/.gemini/settings.json"
assert_nofile "$D/.agents/skills"
assert_nofile "$D/CLAUDE.md"
assert_file "$D/.agents/scripts/keelcode"
rm -rf "$D"
D=$(fresh); inst --target "$D" --plugin --agents codex
assert_nofile "$D/.agents/skills"
assert_nofile "$D/CLAUDE.md"
assert_file "$D/AGENTS.md"
rm -rf "$D"

t "windows-installer"
assert_file "$ROOT/install.ps1"
assert_grep "$ROOT/install.ps1" "install.sh"
assert_grep "$ROOT/install.ps1" "Git"
assert_grep "$ROOT/skills/keelcode-setup/SKILL.md" "extensionPath"

t "obsolete-skill-removed"
D=$(fresh); mkdir -p "$D/.agents/skills/keelcode-ship" "$D/.claude/skills/keelcode-ship"
printf -- '---\nname: keelcode-ship\ndescription: old\n---\n' > "$D/.agents/skills/keelcode-ship/SKILL.md"
cp "$D/.agents/skills/keelcode-ship/SKILL.md" "$D/.claude/skills/keelcode-ship/SKILL.md"
inst --target "$D" --agents claude
assert_nofile "$D/.agents/skills/keelcode-ship"
assert_nofile "$D/.claude/skills/keelcode-ship"
rm -rf "$D"

# ---------- security ----------
t "git-safety-all-tracked"
R=$(gitrepo); stage "$R" src/config.js "const stripe = 'sk_""live_abcdefghijklmnopqrstuvwx';"; git -C "$R" commit -qm "add config" --no-verify
[ "$(safe_rc "$R")" = 0 ] && ok || no "nothing staged should pass"
[ "$(safe_rc "$R" --all)" = 1 ] && ok || no "--all should find a committed secret"
assert_grep /tmp/keelcode-safe.log "src/config.js:1"
assert_nogrep /tmp/keelcode-safe.log "abcdefghijklmnopqrstuvwx"
rm -rf "$R"

t "audit"
R=$(gitrepo); inst --target "$R" --agents codex
mkdir -p "$R/src"
printf 'const run = (code) => eval(code);\nel.innerHTML = userInput;\n' > "$R/src/app.js"
printf 'import subprocess\nsubprocess.run(cmd, shell=True)\nrequests.get(url, verify=False)\n' > "$R/src/job.py"
git -C "$R" add -A; git -C "$R" commit -qm "code" --no-verify
[ "$(ae_rc "$R" audit)" = 0 ] && ok || no "audit with only review warnings should pass: $(tail -5 /tmp/keelcode-cli.log)"
for s in "Secrets in tracked files: none" "src/app.js:1" "eval" "src/job.py:2" "shell=True" "verify=False" "Dependencies" "RESULT: PASS"; do assert_grep /tmp/keelcode-cli.log "$s"; done
stage "$R" src/keys.js "const k = 'AKIA""IOSFODNN7EXAMPLE';"; git -C "$R" commit -qm keys --no-verify
[ "$(ae_rc "$R" audit)" = 1 ] && ok || no "audit should fail on a committed secret"
assert_grep /tmp/keelcode-cli.log "src/keys.js"
assert_grep /tmp/keelcode-cli.log "rotate"
rm -rf "$R"

t "security-skill-routing"
assert_file "$ROOT/skills/keelcode-security/SKILL.md"
assert_file "$ROOT/skills/keelcode-security/references/threat-model.md"
assert_grep "$ROOT/hooks/session-start.sh" "keelcode-security"
assert_grep "$ROOT/template/AGENTS.md" "keelcode-security"
assert_grep "$ROOT/template/AGENTS.small.md" "keelcode-security"
assert_grep "$ROOT/skills/keelcode-review/references/hardening.md" "keelcode-security"
assert_file "$ROOT/evals/security-audit-finds-hardcoded-secret/prompt.md"

# ---------- database ----------
t "database-guard"
GG="$ROOT/hooks/git-guard.sh"
gg() { printf '{"tool_name":"Bash","tool_input":{"command":%s}}' "$(python3 -c 'import json,sys; print(json.dumps(sys.argv[1]))' "$1")" | bash "$GG"; }
for cmd in "npx prisma migrate reset" "npx prisma db push --force-reset" "prisma db push --accept-data-loss" "rails db:drop" "bin/rails db:reset" "php artisan migrate:fresh" "php artisan db:wipe" "python manage.py flush" "dropdb shop" "supabase db reset" "redis-cli FLUSHALL" "psql -c 'DROP TABLE users'" "mysql -e \"truncate table orders\"" "psql -c 'delete from users'" "mongosh --eval 'db.dropDatabase()'" "sequelize db:drop" "npx knex migrate:rollback --all"; do
  out=$(gg "$cmd")
  printf '%s' "$out" | grep -q '"ask"' && ok || no "db command not guarded: $cmd"
done
for cmd in "npx prisma migrate dev --name add_users" "rails db:migrate" "php artisan migrate" "python manage.py migrate" "psql -c 'select * from users'" "psql -c \"delete from sessions where expires_at < now()\"" "grep -r DROP migrations/" "cat schema.sql"; do
  out=$(gg "$cmd")
  [ -z "$out" ] && ok || no "safe db command flagged: $cmd -> $out"
done

t "migration-check"
R=$(gitrepo); inst --target "$R" --agents codex
mkdir -p "$R/migrations"
printf 'CREATE TABLE users (id bigint primary key, email text);\nCREATE INDEX users_email ON users (email);\n' > "$R/migrations/001_users.sql"
git -C "$R" add -A; git -C "$R" commit -qm base --no-verify
[ "$(ae_rc "$R" migration-check --all)" = 0 ] && ok || no "safe migrations should pass: $(tail -5 /tmp/keelcode-cli.log)"
assert_grep /tmp/keelcode-cli.log "RESULT: PASS"
printf 'ALTER TABLE users DROP COLUMN email;\nALTER TABLE users ALTER COLUMN id TYPE text;\nTRUNCATE orders;\n' > "$R/migrations/002_cleanup.sql"
printf 'class M(migrations.Migration):\n    operations = [migrations.RemoveField(model_name="user", name="age")]\n' > "$R/migrations/0003_remove_age.py"
git -C "$R" add -A
[ "$(ae_rc "$R" migration-check)" = 1 ] && ok || no "destructive migration should fail"
for s in "002_cleanup.sql:1" "DROP COLUMN" "002_cleanup.sql:2" "002_cleanup.sql:3" "0003_remove_age.py:2" "RemoveField" "expand" "RESULT: FAIL"; do assert_grep /tmp/keelcode-cli.log "$s"; done
assert_nogrep /tmp/keelcode-cli.log "001_users.sql"
printf 'ALTER TABLE users DROP COLUMN legacy; -- keelcode-allow: column unused since v2, backup taken\n' > "$R/migrations/002_cleanup.sql"; rm "$R/migrations/0003_remove_age.py"; git -C "$R" add -A
[ "$(ae_rc "$R" migration-check)" = 0 ] && ok || no "allowed line should pass: $(tail -5 /tmp/keelcode-cli.log)"
printf 'CREATE INDEX orders_user ON orders (user_id);\n' > "$R/migrations/004_idx.sql"; git -C "$R" add -A
ae_rc "$R" migration-check >/dev/null; assert_grep /tmp/keelcode-cli.log "CONCURRENTLY"
rm -rf "$R"

t "database-skill-routing"
assert_file "$ROOT/skills/keelcode-database/SKILL.md"
assert_file "$ROOT/skills/keelcode-database/references/migration-review.md"
for f in "$ROOT/hooks/session-start.sh" "$ROOT/template/AGENTS.md" "$ROOT/template/AGENTS.small.md" "$ROOT/skills/keelcode-workflow/SKILL.md"; do assert_grep "$f" "keelcode-database"; done
assert_file "$ROOT/evals/database-rename-column-is-safe/prompt.md"

# ---------- update notice ----------
t "update-notice"
R=$(gitrepo); inst --target "$R" --agents codex
VER=$(sed -n 's/^VERSION="\(.*\)"/\1/p' "$INSTALL")
assert_file "$R/.agents/.keelcode-version"
[ "$(cat "$R/.agents/.keelcode-version")" = "$VER" ] && ok || no "version file should hold $VER"
U=$(mktemp -d); C=$(mktemp -d)
printf '{\n  "name": "keelcode",\n  "version": "99.1.0"\n}\n' > "$U/plugin.json"
UURL="file://$U/plugin.json"; command -v cygpath >/dev/null 2>&1 && UURL="file:///$(cygpath -m "$U")/plugin.json"   # native curl on Windows
up() { (cd "$R" && KEELCODE_NO_UPDATE_CHECK= XDG_CACHE_HOME="$C" KEELCODE_UPDATE_URL="$UURL" bash "$AE" status >/tmp/keelcode-cli.log 2>&1); }
up; assert_grep /tmp/keelcode-cli.log "Update available: $VER → 99.1.0"
printf '{ "version": "0.0.1" }\n' > "$U/plugin.json"
up; assert_grep /tmp/keelcode-cli.log "Update available: $VER → 99.1.0"   # cached for a day
rm -rf "$C"; mkdir -p "$C"
up; assert_nogrep /tmp/keelcode-cli.log "Update available"
printf '{ "version": "%s" }\n' "$VER" > "$U/plugin.json"; rm -rf "$C"; mkdir -p "$C"
up; assert_nogrep /tmp/keelcode-cli.log "Update available"
printf '{ "version": "99.1.0" }\n' > "$U/plugin.json"; rm -rf "$C"; mkdir -p "$C"
(cd "$R" && KEELCODE_NO_UPDATE_CHECK=1 XDG_CACHE_HOME="$C" KEELCODE_UPDATE_URL="$UURL" bash "$AE" status >/tmp/keelcode-cli.log 2>&1)
assert_nogrep /tmp/keelcode-cli.log "Update available"
(cd "$R" && KEELCODE_NO_UPDATE_CHECK= XDG_CACHE_HOME="$C" KEELCODE_UPDATE_URL="file:///nonexistent/x.json" bash "$AE" status >/tmp/keelcode-cli.log 2>&1) && ok || no "status must not fail offline"
assert_nogrep /tmp/keelcode-cli.log "Update available"
inst --target "$R" --uninstall; assert_nofile "$R/.agents/.keelcode-version"
rm -rf "$R" "$U" "$C"

t "hook-refreshes-after-update"
D=$(fresh); inst --target "$D" --plugin; printf "REAL\n" > "$D/.agents/project/profile.md"
echo '{}' | CLAUDE_PROJECT_DIR="$D" CLAUDE_PLUGIN_ROOT="$ROOT" bash "$HOOK" > /tmp/keelcode-hook.log 2>&1
assert_nogrep /tmp/keelcode-hook.log "was updated"
printf '2.0.0\n' > "$D/.agents/.keelcode-version"
echo '{}' | CLAUDE_PROJECT_DIR="$D" CLAUDE_PLUGIN_ROOT="$ROOT" bash "$HOOK" > /tmp/keelcode-hook.log 2>&1
assert_grep /tmp/keelcode-hook.log "KeelCode was updated (2.0.0"
assert_grep /tmp/keelcode-hook.log "keelcode-setup"
rm -f "$D/.agents/.keelcode-version"
echo '{}' | CLAUDE_PROJECT_DIR="$D" CLAUDE_PLUGIN_ROOT="$ROOT" bash "$HOOK" > /tmp/keelcode-hook.log 2>&1
assert_grep /tmp/keelcode-hook.log "KeelCode was updated (older"
rm -rf "$D"
assert_grep "$ROOT/README.md" "## Updating"
assert_grep "$ROOT/INSTALL.md" "claude plugin update keelcode@keelcode"

# ---------- algorithms ----------
t "scale"
R=$(gitrepo); inst --target "$R" --agents codex
cat > "$R/lin.py" <<'PYX'
import sys
n = int(sys.argv[1]); s = 0
for i in range(n * 40):
    s += i
PYX
cat > "$R/quad.py" <<'PYX'
import sys
n = int(sys.argv[1]); s = 0
for i in range(n):
    for j in range(n):
        s += 1
PYX
[ "$(ae_rc "$R" scale --start 2000 --budget 1500 -- python3 lin.py {n})" = 0 ] && ok || no "scale linear failed: $(tail -5 /tmp/keelcode-cli.log)"
grep -q -- "Growth: O(n)" /tmp/keelcode-cli.log && ok || { no "expected Growth: O(n)"; cat /tmp/keelcode-cli.log; }
assert_grep /tmp/keelcode-cli.log "n=2000"
[ "$(ae_rc "$R" scale --start 150 --budget 1500 -- python3 quad.py {n})" = 0 ] && ok || no "scale quadratic failed: $(tail -5 /tmp/keelcode-cli.log)"
grep -q -- "Growth: O(n²)" /tmp/keelcode-cli.log && ok || { no "expected Growth: O(n²)"; cat /tmp/keelcode-cli.log; }
assert_grep /tmp/keelcode-cli.log "slope"
[ "$(ae_rc "$R" scale -- python3 lin.py)" = 2 ] && ok || no "scale without {n} should be a usage error"
assert_grep /tmp/keelcode-cli.log "{n}"
[ "$(ae_rc "$R" scale --start 10 -- python3 -c 'import sys; sys.exit(3)' {n})" = 1 ] && ok || no "failing command should fail"
[ "$(ae_rc "$R" scale --sizes 100,200,400 -- python3 lin.py {n})" = 0 ] && ok || no "explicit sizes failed"
assert_grep /tmp/keelcode-cli.log "n=400"
rm -rf "$R"

t "algorithms-skill-routing"
assert_file "$ROOT/skills/keelcode-algorithms/SKILL.md"
assert_file "$ROOT/skills/keelcode-algorithms/references/patterns.md"
assert_file "$ROOT/skills/keelcode-algorithms/references/complexity.md"
for f in "$ROOT/hooks/session-start.sh" "$ROOT/template/AGENTS.md" "$ROOT/template/AGENTS.small.md" "$ROOT/skills/keelcode-workflow/SKILL.md" "$ROOT/skills/keelcode-optimize/SKILL.md" "$ROOT/skills/keelcode-help/references/guide.md" "$ROOT/README.md"; do assert_grep "$f" "keelcode-algorithms"; done
assert_grep "$ROOT/skills/keelcode-algorithms/SKILL.md" "keelcode scale"
assert_grep "$ROOT/skills/keelcode-algorithms/SKILL.md" "brute"
assert_file "$ROOT/evals/algorithms-improves-big-o/prompt.md"

# ---------- release ----------
t "versions-consistent"
[ "$(bash "$ROOT/scripts/release.sh" --check >/tmp/keelcode-rel.log 2>&1; echo $?)" = 0 ] && ok || no "versions differ: $(cat /tmp/keelcode-rel.log)"
assert_grep /tmp/keelcode-rel.log "All versions match"

t "release-script"
C=$(mktemp -d); (cd "$ROOT" && git ls-files -z --cached --others --exclude-standard | xargs -0 tar -cf - 2>/dev/null) | tar -xf - -C "$C"
OLD=$(sed -n 's/^VERSION="\(.*\)"/\1/p' "$C/install.sh")
[ "$(bash "$C/scripts/release.sh" "$OLD" >/tmp/keelcode-rel.log 2>&1; echo $?)" = 2 ] && ok || no "same version should be refused"
[ "$(bash "$C/scripts/release.sh" 1.0.0 >/tmp/keelcode-rel.log 2>&1; echo $?)" = 2 ] && ok || no "older version should be refused"
[ "$(bash "$C/scripts/release.sh" 3.x >/tmp/keelcode-rel.log 2>&1; echo $?)" = 2 ] && ok || no "bad version should be refused"
printf '# Changelog\n\n## Unreleased\n- Added a thing.\n\n## %s — 2026-01-01\n- Old.\n' "$OLD" > "$C/CHANGELOG.md"
[ "$(bash "$C/scripts/release.sh" 99.1.0 --date 2027-02-03 >/tmp/keelcode-rel.log 2>&1; echo $?)" = 0 ] && ok || no "release failed: $(cat /tmp/keelcode-rel.log)"
for f in .claude-plugin/plugin.json .codex-plugin/plugin.json gemini-extension.json; do assert_grep "$C/$f" '"version": "99.1.0"'; done
assert_grep "$C/install.sh" 'VERSION="99.1.0"'
assert_grep "$C/template/AGENTS.md" "KeelCode v99.1\."
assert_grep "$C/template/AGENTS.small.md" "KeelCode v99.1 "
assert_grep "$C/CHANGELOG.md" "## 99.1.0 — 2027-02-03"
assert_nogrep "$C/CHANGELOG.md" "## Unreleased"
assert_grep "$C/CHANGELOG.md" "Added a thing."
[ "$(bash "$C/scripts/release.sh" --check >/dev/null 2>&1; echo $?)" = 0 ] && ok || no "versions inconsistent after release"
printf '# Changelog\n\n## 99.1.0 — 2027-02-03\n- x\n' > "$C/CHANGELOG.md"
[ "$(bash "$C/scripts/release.sh" 99.2.0 >/tmp/keelcode-rel.log 2>&1; echo $?)" = 0 ] && ok || no "release without Unreleased failed"
assert_grep "$C/CHANGELOG.md" "## 99.2.0 — "
assert_grep /tmp/keelcode-rel.log "CHANGELOG"
sed -i.bak 's/"version": "99.2.0"/"version": "99.0.0"/' "$C/gemini-extension.json"
[ "$(bash "$C/scripts/release.sh" --check >/tmp/keelcode-rel.log 2>&1; echo $?)" = 1 ] && ok || no "--check should catch a mismatch"
assert_grep /tmp/keelcode-rel.log "gemini-extension.json"
rm -rf "$C"

t "contributing-guide"
assert_file "$ROOT/CONTRIBUTING.md"
for s in "scripts/release.sh" "session-start.sh" "AGENTS.small.md" "validate-skills" "evals/" "tests/run.sh" "Quick card"; do assert_grep "$ROOT/CONTRIBUTING.md" "$s"; done
assert_grep "$ROOT/README.md" "CONTRIBUTING.md"

# ---------- zero-file mode ----------
t "zero-file-mode"
R=$(gitrepo); KH=$(mktemp -d)
printf '{ "name": "shop", "scripts": { "test": "node --test" } }\n' > "$R/package.json"
git -C "$R" add -A; git -C "$R" commit -qm pkg --no-verify
PK="$ROOT/template/.agents/scripts/keelcode"
zk() { (cd "$R" && KEELCODE_HOME="$KH" bash "$PK" "$@" >/tmp/keelcode-cli.log 2>&1); echo $?; }
clean_tree() { [ -z "$(git -C "$R" status --porcelain)" ] && ok || no "project changed in zero-file mode: $(git -C "$R" status --porcelain | head -5)"; }
# the hook writes nothing and points at the memory folder
echo '{}' | KEELCODE_HOME="$KH" CLAUDE_PROJECT_DIR="$R" CLAUDE_PLUGIN_ROOT="$ROOT" bash "$HOOK" > /tmp/keelcode-hook.log 2>&1
assert_grep /tmp/keelcode-hook.log "Zero-file mode"
assert_grep /tmp/keelcode-hook.log "$KH/projects/"
assert_grep /tmp/keelcode-hook.log "template/.agents/scripts/keelcode"
assert_grep /tmp/keelcode-hook.log "keelcode-setup"
clean_tree
# setup: discover --write keeps everything outside the project
[ "$(zk discover --write)" = 0 ] && ok || no "discover failed: $(tail -3 /tmp/keelcode-cli.log)"
MEM=$( (cd "$R" && KEELCODE_HOME="$KH" bash "$PK" where) )
case "$MEM" in "$KH"/projects/*) ok ;; *) no "memory folder should be under KEELCODE_HOME: $MEM" ;; esac
for f in facts.md profile.md lessons.md; do assert_file "$MEM/project/$f"; done
assert_grep /tmp/keelcode-cli.log "Memory folder"
clean_tree
# status, verify, spec, handoff, learn, bench all use the memory folder
[ "$(zk status)" = 0 ] && ok || no "status failed"
assert_grep /tmp/keelcode-cli.log "Mode: zero-file"
assert_grep /tmp/keelcode-cli.log "Set up: yes"
zk verify >/dev/null; assert_file "$MEM/recipes/checks.sh"; assert_file "$MEM/project/last-verify.txt"
[ "$(zk spec new A1 dark-mode "Dark mode")" = 0 ] && ok || no "spec new failed: $(cat /tmp/keelcode-cli.log)"
assert_file "$MEM/specs/A1-dark-mode/spec.md"
zk handoff >/dev/null; zk learn on >/dev/null
assert_file "$MEM/project/learning-mode"
zk bench --name t -- true >/dev/null
clean_tree
assert_nofile "$R/AGENTS.md"; assert_nofile "$R/.agents"; assert_nofile "$R/.gitignore"; assert_nofile "$R/docs"
# once the profile is real, the hook says "set up" and carries lessons and learning mode from the memory folder
printf 'REAL\n' > "$MEM/project/profile.md"
printf '# Lessons\n\n## Rules\n\n- Prefer small functions — because review — 2026-12-01\n' > "$MEM/project/lessons.md"
echo '{}' | KEELCODE_HOME="$KH" CLAUDE_PROJECT_DIR="$R" CLAUDE_PLUGIN_ROOT="$ROOT" bash "$HOOK" > /tmp/keelcode-hook.log 2>&1
assert_grep /tmp/keelcode-hook.log "Project status: set up"
assert_grep /tmp/keelcode-hook.log "Prefer small functions"
assert_grep /tmp/keelcode-hook.log "Learning mode is ON"
assert_nogrep /tmp/keelcode-hook.log "KeelCode was updated"
clean_tree
# a project that already uses docs/specs keeps its specs there
mkdir -p "$R/docs/specs"; zk spec new B2 export "Export" >/dev/null; assert_file "$R/docs/specs/B2-export/spec.md"
rm -rf "$R" "$KH"

t "zero-file-clean"
R=$(gitrepo); KH=$(mktemp -d); inst --target "$R" --plugin
printf 'My stack notes\n' > "$R/.agents/project/profile.md"
printf '# Notes\nkeep me\n' > "$R/README.md"
git -C "$R" add -A; git -C "$R" commit -qm keel --no-verify
(cd "$R" && KEELCODE_HOME="$KH" bash "$ROOT/template/.agents/scripts/keelcode" clean >/tmp/keelcode-cli.log 2>&1) && ok || no "clean failed: $(cat /tmp/keelcode-cli.log)"
MEM=$( (cd "$R" && KEELCODE_HOME="$KH" bash "$ROOT/template/.agents/scripts/keelcode" where) )
assert_grep "$MEM/project/profile.md" "My stack notes"
for f in AGENTS.md CLAUDE.md .agents .gitattributes .gitignore; do assert_nofile "$R/$f"; done
assert_grep "$R/README.md" "keep me"
(cd "$R" && KEELCODE_HOME="$KH" bash "$ROOT/template/.agents/scripts/keelcode" clean >/tmp/keelcode-cli.log 2>&1)
assert_grep /tmp/keelcode-cli.log "Nothing to clean"
# a project's own AGENTS.md text survives clean
R2=$(gitrepo); printf '# Our rules\nUse tabs.\n' > "$R2/AGENTS.md"; inst --target "$R2" --plugin
(cd "$R2" && KEELCODE_HOME="$KH" bash "$ROOT/template/.agents/scripts/keelcode" clean >/dev/null 2>&1)
assert_grep "$R2/AGENTS.md" "Use tabs."; assert_nogrep "$R2/AGENTS.md" "keelcode:begin"
rm -rf "$R" "$R2" "$KH"

t "token-budget"
# What every session pays for, and what each skill costs when it loads. Keep these small.
D=$(fresh); (cd "$D" && git init -q)
c=$(echo '{}' | KEELCODE_HOME="$D/k" CLAUDE_PROJECT_DIR="$D" CLAUDE_PLUGIN_ROOT="$ROOT" bash "$HOOK" | python3 -c 'import json,sys; print(len(json.load(sys.stdin)["hookSpecificOutput"]["additionalContext"]))')
[ "$c" -le 3600 ] && ok || no "zero-file startup context too big: $c chars (budget 3600)"
d=0; for f in "$ROOT"/skills/*/SKILL.md; do n=$(sed -n 's/^description: //p' "$f" | wc -c); d=$((d + n)); [ "$n" -le 200 ] && ok || no "description too long ($n chars): $f"; done
[ "$d" -le 2800 ] && ok || no "all descriptions together too long: $d chars (budget 2800)"
for f in "$ROOT"/skills/*/SKILL.md; do n=$(wc -c < "$f"); [ "$n" -le 3000 ] && ok || no "SKILL.md too big ($n chars, budget 3000; move detail to references/): $f"; done
rm -rf "$D"

# ---------- verify skips when nothing changed ----------
t "verify-unchanged-skip"
R=$(gitrepo); inst --target "$R" --plugin; CNT=$(mktemp)
printf '#!/usr/bin/env bash\nset -e\nCONFIGURED=1\necho run >> "%s"\n[ ! -f FAILME ]\necho ok\n' "$CNT" > "$R/.agents/recipes/checks.sh"
git -C "$R" add -A; git -C "$R" commit -qm setup --no-verify
runs() { wc -l < "$CNT" | tr -d ' '; }
[ "$(ae_rc "$R" verify)" = 0 ] && ok || no "first verify failed: $(tail -5 /tmp/keelcode-cli.log)"
[ "$(runs)" = 1 ] && ok || no "checks should run once, ran $(runs)"
[ "$(ae_rc "$R" verify)" = 0 ] && ok || no "second verify failed"
[ "$(runs)" = 1 ] && ok || no "unchanged code should not re-run checks (ran $(runs))"
assert_grep /tmp/keelcode-cli.log "RESULT: PASS"
assert_grep /tmp/keelcode-cli.log "unchanged since the last PASS"
# committing the same code keeps the PASS
echo "x" > "$R/new.txt"; ae_rc "$R" verify >/dev/null; n=$(runs)
git -C "$R" add -A; git -C "$R" commit -qm add --no-verify
ae_rc "$R" verify >/dev/null; [ "$(runs)" = "$n" ] && ok || no "a commit of the verified code should not re-run checks"
# handoff and other memory notes don't count as code changes
echo "note" > "$R/.agents/project/handoff.md"; ae_rc "$R" verify >/dev/null; [ "$(runs)" = "$n" ] && ok || no "memory notes should not invalidate the PASS"
# any real change re-runs
echo "y" >> "$R/new.txt"; ae_rc "$R" verify >/dev/null; [ "$(runs)" = $((n + 1)) ] && ok || no "an edit must re-run checks"
echo "z" > "$R/untracked.js"; ae_rc "$R" verify >/dev/null; [ "$(runs)" = $((n + 2)) ] && ok || no "a new file must re-run checks"
# --force always runs; a changed recipe re-runs; a different --base re-runs
ae_rc "$R" verify --force >/dev/null; [ "$(runs)" = $((n + 3)) ] && ok || no "--force must run"
echo "# tweak" >> "$R/.agents/recipes/checks.sh"; ae_rc "$R" verify >/dev/null; [ "$(runs)" = $((n + 4)) ] && ok || no "a changed recipe must re-run"
ae_rc "$R" verify --base main >/dev/null; [ "$(runs)" = $((n + 5)) ] && ok || no "a different --base must re-run"
# a FAIL is never cached
touch "$R/FAILME"; [ "$(ae_rc "$R" verify)" = 1 ] && ok || no "should fail"
[ "$(ae_rc "$R" verify)" = 1 ] && ok || no "a failure must not be cached"
[ "$(runs)" = $((n + 7)) ] && ok || no "failed runs must re-run each time"
rm -f "$R/FAILME"; [ "$(ae_rc "$R" verify)" = 0 ] && ok || no "should pass again"
rm -rf "$R" "$CNT"

echo "passed: $pass  failed: $failed"
[ "$failed" -eq 0 ]
