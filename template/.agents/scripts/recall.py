#!/usr/bin/env python3
"""Learn from past chats: collect what the user corrected and what kept failing.

usage: recall.py --root PROJECT [--days 30] [--exclude-session ID] [--out FILE] [--from PATH ...] [--quiet]

Reads the chat histories that AI coding agents keep on this machine, for this project only:
  ~/.claude/projects/**/*.jsonl  (Claude Code)    ~/.codex/sessions/**/*.jsonl  (Codex)
  plus any --from file or folder of .jsonl transcripts (other agents).
A transcript belongs to the project when its "cwd" is the project root.

Writes a short digest (40 lines or fewer, facts only) to .agents/project/recall.md:
  - the user's corrections ("no, ...", "you forgot ...", "that's not what I asked ..."), newest first
  - checks that failed (RESULT: FAIL, guard BLOCKED, evidence MISSING), counted per session
  - the first request of each recent session
and reports how many corrections are newer than lessons.md, so they can be turned into lessons.
Nothing leaves the machine. The digest quotes the user, so it is git-ignored by default.
"""
import argparse
import datetime as dt
import glob
import json
import os
import re
import sys

CORRECTION = re.compile(
    r"^(no|nope|wrong|stop|don'?t|do not|never|undo|revert|actually|instead)\b"
    r"|that'?s not|thats not|not what i|you forgot|you didn'?t|you did not|i told you|i said|"
    r"why did you|not like that|that'?s wrong|this is wrong|please don'?t|stop doing",
    re.I,
)
FAIL_MARKERS = [("RESULT: FAIL", "keelcode verify / design-diff RESULT: FAIL"),
                ("BLOCKED ", "test guard BLOCKED (skipped or focused test)"),
                ("MISSING ", "spec evidence MISSING (AC without a test)")]


def real(p):
    """Comparable form of a path: resolved, and case-folded where the file system ignores case (Windows)."""
    try:
        p = os.path.realpath(p)
    except OSError:
        pass
    return os.path.normcase(p)


def parse_time(s):
    if not isinstance(s, str):
        return None
    try:
        return dt.datetime.fromisoformat(s.replace("Z", "+00:00")).timestamp()
    except ValueError:
        return None


def user_texts(obj):
    """Text the human typed in this transcript line, or [] (tool results, sub-agents, injected text excluded)."""
    if not isinstance(obj, dict) or obj.get("isSidechain"):
        return []
    msg = obj.get("message") if isinstance(obj.get("message"), dict) else obj.get("payload")
    if not isinstance(msg, dict) or msg.get("role") != "user":
        return []
    c = msg.get("content")
    parts = []
    if isinstance(c, str):
        parts = [c]
    elif isinstance(c, list):
        parts = [x.get("text", "") for x in c if isinstance(x, dict) and x.get("type") in ("text", "input_text")]
    out = []
    for t in parts:
        t = (t or "").strip()
        if not t or t.startswith("<") or t.startswith("[Request interrupted") or t.startswith("Caveat:"):
            continue
        out.append(re.sub(r"\s+", " ", t))
    return out


def session_info(path, root, exclude):
    """Return (session_time, texts, failures) if the transcript belongs to root, else None."""
    cwd_ok = False
    sid_bad = os.path.splitext(os.path.basename(path))[0] == exclude if exclude else False
    first_time = None
    texts, fails = [], set()
    try:
        fh = open(path, encoding="utf-8", errors="replace")
    except OSError:
        return None
    with fh:
        for i, line in enumerate(fh):
            try:
                obj = json.loads(line)
            except ValueError:
                continue
            if not isinstance(obj, dict):
                continue
            payload = obj.get("payload") if isinstance(obj.get("payload"), dict) else {}
            cwd = obj.get("cwd") or payload.get("cwd")
            if isinstance(cwd, str) and real(cwd) == root:
                cwd_ok = True
            if exclude and exclude in (obj.get("sessionId"), payload.get("id")):
                sid_bad = True
            if first_time is None:
                first_time = parse_time(obj.get("timestamp") or payload.get("timestamp"))
            if i > 60 and not cwd_ok:
                return None
            texts.extend(user_texts(obj))
            for marker, label in FAIL_MARKERS:
                if marker in line:
                    fails.add(label)
    if not cwd_ok or sid_bad:
        return None
    return (first_time or os.path.getmtime(path), texts, fails)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", required=True)
    ap.add_argument("--days", type=int, default=30)
    ap.add_argument("--exclude-session", default="")
    ap.add_argument("--out", default="")
    ap.add_argument("--from", dest="extra", action="append", default=[])
    ap.add_argument("--quiet", action="store_true")
    a = ap.parse_args()

    root = real(a.root)
    home = os.environ.get("HOME") or os.path.expanduser("~")  # Python ignores HOME on Windows; Git Bash sets it
    sources = [os.path.join(home, ".claude", "projects"), os.path.join(home, ".codex", "sessions")] + a.extra
    files = []
    for s in sources:
        if os.path.isfile(s):
            files.append(s)
        elif os.path.isdir(s):
            files.extend(glob.glob(os.path.join(s, "**", "*.jsonl"), recursive=True))
    cutoff = dt.datetime.now().timestamp() - a.days * 86400
    files = [f for f in files if os.path.getmtime(f) >= cutoff]
    files.sort(key=os.path.getmtime, reverse=True)
    files = files[:300]

    sessions = []
    for f in files:
        info = session_info(f, root, a.exclude_session)
        if info:
            agent = "codex" if os.sep + ".codex" + os.sep in f else ("claude" if os.sep + ".claude" + os.sep in f else "other")
            sessions.append((info[0], agent, info[1], info[2]))
    sessions.sort(key=lambda s: s[0], reverse=True)

    out = a.out or os.path.join(a.root, ".agents", "project", "recall.md")
    lessons = os.path.join(os.path.dirname(out), "lessons.md")
    lessons_time = os.path.getmtime(lessons) if os.path.exists(lessons) else 0

    corrections, tasks, fail_count, new = [], [], {}, 0
    for when, agent, texts, fails in sessions:
        day = dt.datetime.fromtimestamp(when).strftime("%Y-%m-%d")
        task_done = False
        for t in texts:
            if CORRECTION.search(t[:200]):
                corrections.append(f'- {day} ({agent}): "{t[:180]}"')
                if when > lessons_time:
                    new += 1
            elif not task_done:
                tasks.append(f'- {day} ({agent}): "{t[:120]}"')
                task_done = True
        for f in fails:
            fail_count[f] = fail_count.get(f, 0) + 1

    lines = ["# Recall from past chats (generated)", "",
             f"{len(sessions)} past sessions in this project from the last {a.days} days. "
             f"New corrections since lessons.md was last updated: {new}.",
             "Facts only. Turn repeated corrections into one-line rules in lessons.md (keelcode-improve). Regenerate with `keelcode recall`.", ""]
    lines += ["## Your corrections (newest first)"] + (corrections[:12] or ["- none found"]) + [""]
    lines += ["## Checks that failed (sessions)"] + ([f"- {k}: {v}" for k, v in sorted(fail_count.items(), key=lambda x: -x[1])][:4] or ["- none found"]) + [""]
    lines += ["## Recent requests"] + (tasks[:8] or ["- none found"])
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with open(out, "w", encoding="utf-8") as fh:
        fh.write("\n".join(lines) + "\n")
    if not a.quiet:
        print(f"Scanned {len(files)} transcripts: {len(sessions)} past sessions in this project, "
              f"{len(corrections)} corrections ({new} new since lessons.md), "
              f"{sum(fail_count.values())} failed-check sessions.")
        print(f"Wrote {os.path.relpath(out, a.root)}")


if __name__ == "__main__":
    main()
