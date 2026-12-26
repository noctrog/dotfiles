---
name: interrogate
description: >-
  Perform an adversarial, high-signal code review of a diff, branch, or pull request.
  Use when the user asks for a code review, PR review, or second opinion to find real bugs, design flaws, and edge cases.
---

# Interrogate (Adversarial Code Review)

Actively try to break the change. Prioritize real defects over style commentary.

## Procedure

1. **Inspect the full diff and surrounding context.** Do not review diff hunks in isolation—read the surrounding functions, callers, and tests to understand intent and invariants.
2. **Attack the change across high-value dimensions:**
   - **Correctness & edge cases**: empty inputs, boundary values, off-by-one, partial failures, idempotency, encoding/quoting.
   - **State & concurrency**: race conditions, stale caches, ordering dependencies, leaked resources/temp files.
   - **Contracts & compatibility**: breaking API/CLI/schema changes, mismatched callers, silent behavior shifts.
   - **Error handling & security**: swallowed errors, unchecked exit codes, injection/path traversal, secret exposure.
   - **Tests**: Do tests actually exercise the changed behavior, or only mock it away?
3. **Filter ruthlessly.** Drop stylistic nitpicks, speculative "what-ifs" that cannot happen under real invariants, and preferences not backed by project conventions.
4. **Verify findings against code.** Re-read the exact lines before reporting so every finding is factual and reproducible.

## Output Format

Order findings by severity (**Critical**, **High**, **Medium**, **Minor**). For each finding include:
- Exact `file:line` reference
- Concrete failure scenario (how it breaks in practice)
- Minimal, actionable fix

If the change is solid and has no material issues, say so directly—do not invent nitpicks to look thorough.
