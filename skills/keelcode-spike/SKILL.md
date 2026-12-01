---
name: keelcode-spike
description: Prove or kill one risky assumption with throwaway code before a plan rests on it. Use when a plan depends on something this codebase has not done yet, such as a new library, external API, platform behaviour, or an approach nobody is sure works.
---

# Spike

## Quick card

1. Write 3 lines: **Question** (one thing that must be true), **Pass** (what you will see if yes), **Fail means** (what changes in the plan).
2. Search the repo first. Already answered? Report the file and line. Stop.
3. Run `mktemp -d` and work ONLY in that folder, never in the repo.
4. Write the smallest program that tests the question against the real library or API, in test or sandbox mode.
5. Run it. Copy the exact command and output.
6. Stop as soon as you know: Yes, No, or Partly (with the limit).
7. Report in the Result format below. Delete nothing in the repo, because you added nothing to it.

Time limit: 30 minutes.
Never: use production, real accounts or real payments; copy spike code into the build.

The rest of this file explains each step. Read the part you need when a step is unclear.

A spike answers one question with throwaway code. It proves or kills an approach before the build plan rests on it.

## Input

A spike brief, three lines:

- **Question:** the one thing that must be true for the plan to work.
- **Pass:** the observable result that means yes.
- **Fail means:** what changes in the plan if the answer is no.

No brief? Write one in those three lines first, from the ticket and triage's Why.

## Steps

1. Look for prior art first: the dependency files, the tools the app installs or calls, and existing uses in the repo. If the repo already answers the question, return that answer with the file and line. No spike.
2. Make a scratch folder outside the repo with `mktemp -d`. Never inside the repo. Never commit or push it.
3. Write the smallest program that answers the question against the real thing: the real library, the real API in its sandbox or test mode, the real platform. A mock answers nothing. If the question is whether X fixes a failure, first show the failure without X.
4. Run it. Keep the exact command and its output.
5. Stop as soon as the question is answered, either way. Don't polish it, don't extend it into the feature, and write no tests beyond what proves the answer.

Time box: 30 minutes, unless the brief gives one. Inconclusive by then, or blocked earlier? Report what blocked it. Don't widen the spike to chase it.

## Result

Return 3-5 lines plus the evidence:

```
Question: <from the brief>
Tried: <what you built, one line>
Happened: <the command and its output, trimmed>
Answer: Yes | No | Partly, with the limit found (for example "works up to 10 MB, fails above")
Plan impact: <what the plan must keep or change>
```

## Rules

- Real accounts, real payments, production data and shared deployments are off limits. Never run commands that deploy, migrate or push to them (the profile lists them under *Environment*; for example `convex deploy`, `terraform apply`, `prisma migrate deploy`, `firebase deploy`). Use sandbox or test modes. If none exists, stop and say so.
- Secrets come only through the project's secret manager (see the profile) or from a human. Never print them.
- Spike code never gets copied into the build. The build starts fresh under `keelcode-tdd`. The spike's lesson goes into the plan, not its code.
