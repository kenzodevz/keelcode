# <Project>: verify, run and record

<stack>. Verified <date> on <branch> (<commit>). Everything not marked (unverified) was run.

## Prerequisites
- Runtime versions:
- Tools:
- Port for this project's isolated runs: <port>
- Ports never to use:

## Commands
| # | Step | Command | Took |
| --- | --- | --- | --- |
| 1 | Fresh clone | `git clone --branch <branch> <remote> "$SCRATCH/repo"` | |
| 2 | Install | | |
| 3 | Format check | | |
| 4 | Lint | | |
| 5 | Typecheck | | |
| 6 | Tests (each suite) | | |
| 7 | Build | | |
| 8 | Security scan | | |
| 9 | Start app | | |

## Smoke script
```
<complete and runnable; writes video/screenshots to $SCRATCH; closes in finally>
```

## Sign-in
- Secret source: <secret manager entry name, never the value>
- Selectors / flow:
- Success looks like:
- Status: verified <date> | unverified

## Not isolated
| Shared thing | Rule |
| --- | --- |

## Off limits
- <commands that write to shared or production systems>

## Gotchas
- 

## Stop and clean up
```
<kill only the PIDs this run started; remove $SCRATCH>
```

## Not testable here
- 
