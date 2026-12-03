# Threat model in ten minutes

Use this before checking code. Fill it in for the feature or area you're reviewing; keep it in the spec or PR.

## 1. What are we protecting?

List the valuable things: user accounts, personal data, payments, admin powers, API keys, uptime.

## 2. Who can reach it?

| Caller | Trust | Example |
| --- | --- | --- |
| Anonymous visitor | none | public pages, signup, login |
| Logged-in user | own data only | profile, orders |
| Admin | everything, audited | dashboard |
| Other services | only what the key allows | webhooks, cron jobs |

## 3. Where does data come in? (the attack surface)

URL parameters, form and JSON bodies, headers and cookies, file uploads, webhooks, queue messages, third-party API responses, environment and config. Each one is untrusted until validated.

## 4. Where does it go? (the dangerous sinks)

SQL and other queries, shell commands, HTML output, file paths, redirects, outbound HTTP requests, logs, emails, `eval`-like calls, deserialisers (pickle, YAML, Java serialisation).

## 5. STRIDE: one question each

- **Spoofing:** can someone pretend to be another user or service? (auth, tokens, webhook signatures)
- **Tampering:** can someone change data they shouldn't? (access checks, signed values, integrity)
- **Repudiation:** would we know who did it? (audit log for sensitive actions)
- **Information disclosure:** can data leak? (errors, logs, IDOR, over-wide API responses)
- **Denial of service:** can someone make it slow or down? (rate limits, size limits, timeouts, pagination)
- **Elevation of privilege:** can a user become admin? (role checks on the server, mass assignment)

## 6. Output

For each real risk: the path from source to sink, the severity, and the test that will prove it's closed.
