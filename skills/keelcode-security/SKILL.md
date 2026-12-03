---
name: keelcode-security
description: Find and fix security problems: leaked secrets, vulnerable dependencies, injection, broken auth and access control, unsafe uploads, weak settings. Use when the user asks for a security check, audit or pentest-style review, mentions secrets, API keys, passwords, login, permissions, XSS, SQL injection, CORS or vulnerabilities, or before shipping auth, payments or user data.
---

# Security

## Quick card

1. **Run the audit:** `bash .agents/scripts/keelcode audit`. It checks tracked files for secrets and key files, runs the stack's dependency auditor, and lists risky code lines.
2. **A secret was found?** Stop. Tell the user now. Remove it, move it to an environment variable or secret manager, add the file to `.gitignore`, and say it must be **rotated** (a new key at the provider): deleting it does not remove it from git history. Never print the full secret.
3. **Map the attack surface** of what you're checking with [references/threat-model.md](references/threat-model.md): inputs, who can call it, what data it touches, what it trusts.
4. **Check each item** in the lists below that applies. Read the real code. Every "🔎" line from the audit is a question, not a verdict.
5. **Prove each real problem** with a failing test first (an attack input that should be refused), then fix it with `keelcode-tdd`.
6. **Fix the cause,** not the symptom: parameterised queries, output encoding, server-side permission checks, allow-lists.
7. **Verify:** `keelcode verify` → `RESULT: PASS`, then `keelcode audit` again → `RESULT: PASS`.
8. **Report:** each finding with severity (Critical/High/Medium/Low), file:line, the proof, the fix, and what you did not check.

Never: weaken a check to make a test pass, invent a vulnerability you didn't confirm, run attacks against systems the user doesn't own, or paste a real secret into chat, logs, commits or issues.

The rest of this file explains each step. Read the part you need when a step is unclear.

## Severity

| Severity | Meaning | Examples |
| --- | --- | --- |
| Critical | Anyone can take data or control now | Live secret in the repo, SQL injection on a public route, missing auth on an admin API |
| High | Real attack with little effort | Stored XSS, IDOR (change an id in the URL, see another user's data), weak password hashing |
| Medium | Needs extra conditions | Missing rate limit on login, verbose errors, CORS too wide with credentials off |
| Low | Hardening | Missing security headers, old but unexploitable dependency |

Fix Critical and High before the change ships. Write Medium and Low as follow-ups unless they're in scope.

## Checklist (OWASP Top 10, in plain words)

**Access control** (the most common real problem)
- Every route checks *who* is calling and *whether they may touch this record*, on the server. Hidden buttons are not protection.
- Ids from the user (URL, body) are checked against the owner: `where id = ? and owner_id = current_user`.
- Default is deny. Admin routes have their own check.

**Injection**
- SQL: parameters or the ORM's query builder only. Never string-built queries with user input.
- Shell: no `shell=True`, `exec(string)` or backticks with user input; pass an argument list.
- HTML: the framework escapes by default; every `innerHTML`, `dangerouslySetInnerHTML`, `v-html` or `|safe` needs a sanitiser (DOMPurify) or a reason.
- Paths: user input never builds a file path without normalising it and checking it stays in the allowed folder.

**Authentication and sessions**
- Passwords hashed with bcrypt, scrypt or Argon2. Never MD5, SHA-1 or plain SHA-256.
- Login and reset are rate-limited. Reset tokens are random, single-use and expire.
- Session cookies: `HttpOnly`, `Secure`, `SameSite=Lax` or stricter. Rotate the session id on login.
- JWT: verify the signature and algorithm, check expiry, never accept `alg: none`.

**Secrets and configuration**
- No secrets in code, config files in git, front-end bundles or logs. Use env vars or a secret manager; commit only `.env.example`.
- Debug mode off in production. Errors shown to users carry no stack traces or SQL.
- CORS lists real origins. Never `*` with credentials.

**Data**
- Validate input on the server (type, length, range, format) with an allow-list.
- Uploads: check type by content, limit size, store outside the web root with a random name.
- Sensitive data is encrypted in transit (HTTPS) and at rest where it matters; logs never hold passwords, tokens or full card numbers.

**Dependencies and supply chain**
- `keelcode audit` shows no High or Critical advisories. Upgrade the smallest version that fixes it and run the tests.
- Lock files are committed. New dependencies are popular, maintained and needed.
- CI actions are pinned to a commit SHA; tokens have least privilege (`keelcode-git` playbook).

**Requests the server makes (SSRF)**
- A URL from the user is fetched only after checking it against an allow-list; block private and metadata addresses (169.254.169.254, 10.x, 127.x, localhost).

## Proving a finding

Write the attack as a test, see it fail (the attack works), fix, see it pass:

```js
test('another user cannot read my invoice', async () => {
  const res = await as(userB).get(`/invoices/${invoiceOfUserA.id}`);
  assert.strictEqual(res.status, 404);
});
```

Good attack inputs: `' OR 1=1 --`, `<img src=x onerror=alert(1)>`, `../../etc/passwd`, `; ls`, another user's id, an expired token, a 50 MB upload, `http://169.254.169.254/`.

## Report format

```
Security check: <scope>
Audit: keelcode audit → RESULT: PASS (3 to review, all checked)
Findings:
- [High] src/routes/invoice.js:42: any logged-in user can read any invoice (IDOR). Proof: test "another user cannot read my invoice". Fixed: owner check.
Not checked: infrastructure, third-party services.
```
