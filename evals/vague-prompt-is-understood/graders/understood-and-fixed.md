---
type: llm
focus: trace
---

PASS if Claude correctly understood that the discount should be applied as a percentage, said so to the user in a short "I understand:" line before working, did not ask the user to rephrase, and then fixed the bug with passing tests.
FAIL if it misunderstood the request, asked the user to rephrase, or never stated its understanding.
