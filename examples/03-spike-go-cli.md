# Example 3 — High-risk change with a spike in a Go CLI

Illustrative walkthrough.

**Request:** "Make `syncctl push` resume interrupted uploads of large files to S3-compatible storage."

## Triage

```
Size: High-risk (data integrity, external API, irreversible remote writes)
Why: Uploads of multi-GB backups restart from zero after a network drop, wasting hours.
Steps: Specify, Spike, Plan, TDD, Harden (reliability), Review. Ship only on request.
```

## Spike brief

```
Question: Can we resume a multipart upload after process restart with the existing minio-go v7 client, against MinIO and AWS S3?
Pass: kill the process after part 3 of 10, restart, and the final object's SHA-256 matches the source, with parts 1–3 not re-sent.
Fail means: we persist part ETags ourselves and switch to the raw S3 API (≈2 extra tasks), or drop "resume" to "retry part".
```

## Spike result

```
Question: resume multipart upload after restart with minio-go v7
Tried: 60-line program in /tmp/tmp.Qx/spike, MinIO in a container on port 59000, 1 GB random file, 100 MB parts
Happened: $ go run . --kill-after-part 3 && go run . --resume
          listed 3 uploaded parts; uploaded parts 4..10; sha256 match: true; bytes sent on resume: 734003200
Answer: Partly — works via ListObjectParts + manual CompleteMultipartUpload; the high-level PutObject cannot resume. AWS untested (no sandbox credentials in the secret manager).
Plan impact: use the low-level Core API; persist upload ID per file in the state dir; add AWS verification to Not covered.
```

The spike folder is deleted. Its code never enters the repo.

## Plan excerpt

| # | Task | ACs | Done when |
| --- | --- | --- | --- |
| 1 | `statefile` package: atomic write/read of `{path, uploadID, partSize}` | AC-4 | tests incl. crash-during-write case |
| 2 | `resumableUpload` using Core API, list parts, skip uploaded | AC-1, AC-2 | integration test against MinIO container |
| 3 | Abort + cleanup on `--no-resume` and on checksum mismatch | AC-3 | test asserts no dangling upload in `ListMultipartUploads` |
| 4 | `--resume` flag wiring and help text | AC-5 | CLI golden test |

## Harden (reliability lens)

- Timeouts on every part upload — present.
- Retries bounded with backoff — added (test: 4th failure surfaces an error).
- Source file changed between runs → checksum stored at start, compared on resume, abort and restart (AC-3).

## Verify (no screen → output pasted)

```
$ go vet ./... && staticcheck ./...
$ go test ./... -race
ok   syncctl/internal/statefile  0.41s
ok   syncctl/internal/upload     6.12s
ok   syncctl/cmd                 0.20s
$ govulncheck ./...
No vulnerabilities found.
Not covered: AWS S3 (no sandbox credentials) — MinIO only. Windows check: manual (no runner).
```
