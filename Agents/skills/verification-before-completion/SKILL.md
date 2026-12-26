---
name: verification-before-completion
description: >-
  Require fresh, concrete verification evidence before claiming any task, bug fix, or refactor is
  complete. Use as a final gate before finishing implementation work or reporting success.
---

# Verification Before Completion

**Core rule: Never claim something works, passes, or is fixed without fresh evidence run *after* your final edit.**

## Procedure

1. **Identify the exact verification checks for the change:**
   - Unit / integration tests covering the modified code
   - Typechecker / compiler / syntax check (`bash -n`, `ty`, `cargo check`, `tsc`, etc.)
   - Linter / formatter (`ruff`, etc.)
   - Direct CLI or runtime reproduction of the bug or feature when applicable
2. **Run every relevant check fresh after the last edit.** Do not rely on results from before your final tweak.
3. **Read the actual output and exit code.** Confirm tests actually ran (not 0 tests collected or skipped) and passed without hidden warnings or silent errors.
4. **Inspect `git status` and `git diff`** to confirm no unintended files, debug logs, or stray edits remain.
5. **Report honestly.** State the exact commands run and their results. If something could not be verified (e.g., network-gated, manual UI, or different OS), explicitly call out what remains unverified.
