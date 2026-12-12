---
name: keelcode-security
description: Find and fix security problems. Use for security checks or audits, secrets, API keys, login, permissions, injection, XSS, CORS, vulnerabilities, or before shipping auth or payments.
---

# Security

## Quick card

1. **Run the audit:** `bash .agents/scripts/keelcode audit`. It checks tracked files for secrets and key files, runs the stack's dependency auditor, and lists risky code lines.
2. **A secret was found?** Stop. Tell the user now. Remove it, move it to an environment variable or secret manager, add the file to `.gitignore`, and say it must be **rotated** (a new key at the provider): deleting it does not remove it from git history. Never print the full secret.
3. **Map the attack surface** of what you're checking with [references/threat-model.md](references/threat-model.md): inputs, who can call it, what data it touches, what it trusts.
4. **Check each item** in the checklists in references/guide.md that applies. Read the real code. Every "🔎" line from the audit is a question, not a verdict.
5. **Prove each real problem** with a failing test first (an attack input that should be refused), then fix it with `keelcode-tdd`.
6. **Fix the cause,** not the symptom: parameterised queries, output encoding, server-side permission checks, allow-lists.
7. **Verify:** `keelcode verify` → `RESULT: PASS`, then `keelcode audit` again → `RESULT: PASS`.
8. **Report:** each finding with severity (Critical/High/Medium/Low), file:line, the proof, the fix, and what you did not check.

Never: weaken a check to make a test pass, invent a vulnerability you didn't confirm, run attacks against systems the user doesn't own, or paste a real secret into chat, logs, commits or issues.

Details, reasons and examples for each step: [references/guide.md](references/guide.md). Open it only when a step is unclear.
