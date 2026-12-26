---
name: systematic-debugging
description: >-
  Diagnose and fix bugs using disciplined root-cause investigation before changing code.
  Use whenever investigating a bug, test failure, crash, unexpected behavior, or flaky failure.
---

# Systematic Debugging

**Core rule: Do not propose or apply a fix until you have identified and verified the root cause.**

## Procedure

1. **Reproduce first.**
   - Run the failing command, test, or scenario and read the full error message and stack trace.
   - Confirm you can trigger the failure reliably (or capture exact conditions if intermittent).
2. **Narrow the fault boundary.**
   - Trace the failing value or control path backward from the symptom to its origin.
   - Check recent changes (`git diff`, `git log`) and environment/state assumptions (paths, env vars, versions, permissions).
   - Isolate variables one at a time instead of making speculative multi-file edits.
3. **Form and test a falsifiable hypothesis.**
   - State clearly: *"I expect X because Y; checking Z will confirm or disprove this."*
   - Verify with targeted reads, logs, or minimal test commands. If disproved, discard the hypothesis immediately—do not stack guesses.
4. **Fix the root cause cleanly.**
   - Apply the smallest change at the true source of the bug, not a workaround at the symptom site.
   - Check if the same bug pattern exists in neighboring code (`rg`).
5. **Prove the fix and prevent regressions.**
   - Add or update a regression test covering the failure case when a test suite exists.
   - Re-run the original reproduction and full relevant test suite fresh after the final edit.

## Anti-Patterns to Avoid

- Editing code "to see if it helps" before understanding why it failed.
- Fixing 3 things at once when you haven't proven which one caused the failure.
- Silencing an error instead of fixing why the error occurred.
