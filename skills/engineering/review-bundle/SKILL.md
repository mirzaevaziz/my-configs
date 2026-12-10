---
name: review-bundle
description: Run three reviews (code-review, security-review, simplify) over the current diff, collect every finding into a single markdown file, then hand that file to /grill-with-docs. Use when the user wants the full review flow, says "review-bundle", "3 hil review", "bundle the reviews", or asks to review then grill the findings.
---

# Review Bundle

Runs the user's review flow end to end: **three reviews → one file → grill**.

## Workflow

Do these in order. Do not skip the file-collection step — the grill at the end reads from that file.

### 1. Prep the output file

- Get branch + date for the filename:
  ```bash
  git rev-parse --abbrev-ref HEAD
  date +%Y-%m-%d
  ```
- Output path: `reviews/<date>-<branch>.md` (create the `reviews/` dir if missing).
- Write a header: title, branch, date, and the `git diff --stat` of what's under review.

### 2. Run the three reviews (report-only)

Run each as a **report only** — do NOT apply fixes (`--fix`), this pass only collects findings.

1. `code-review` — correctness bugs + reuse/simplification/efficiency. Default effort `high` unless the user asked otherwise.
2. `security-review` — security review of the pending branch changes.
3. `simplify` — but in **report-only** mode: list the cleanups it would make; do not write them to the tree yet. If `simplify` insists on applying, capture the proposed changes from its output instead.

Run them via the Skill tool. They review the **current diff / pending branch changes**, so make sure the working tree reflects what should be reviewed before starting.

### 3. Collect into one file

Append all three reviews into the single output file from step 1, clearly sectioned:

```markdown
# Review Bundle — <branch> — <date>

## Diff under review
<git diff --stat>

## 1. Code Review (/code-review)
<findings>

## 2. Security Review (/security-review)
<findings>

## 3. Simplify (/simplify)
<proposed cleanups>
```

Preserve each finding's file:line references — they make the grill concrete. Report the final path to the user.

### 4. Grill against docs

Invoke `grill-with-docs` on the collected file:

- Point it at `reviews/<date>-<branch>.md` as the plan/material to stress-test.
- It challenges the findings against the domain model (CONTEXT.md), sharpens terminology, and updates docs (CONTEXT.md, ADRs) inline as decisions crystallise.

## Notes

- This is a **read/analyze** flow by default — fixes are not applied during the bundle. Apply fixes separately after the grill, once decisions are settled.
- One question at a time during the grill phase (grill-with-docs handles its own cadence).
- If there is no diff (clean working tree, no branch changes), tell the user there is nothing to review instead of producing an empty bundle.
