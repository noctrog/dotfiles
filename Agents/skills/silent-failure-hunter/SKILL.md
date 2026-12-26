---
name: silent-failure-hunter
description: >-
  Audit code or a diff specifically for silent failures, swallowed exceptions, unsafe fallbacks,
  and ignored error states. Use when hardening error handling, hunting subtle bugs, or reviewing risky diffs.
---

# Silent Failure Hunter

Find places where code can fail without surfacing an error or while leaving corrupted state behind.

## What to Look For

1. **Swallowed exceptions / errors**:
   - Empty `catch` / `except` blocks or bare `except:` / `catch (e) {}`
   - Returning `null` / `None` / `""` / `{}` / `false` on error when callers cannot distinguish "empty" from "failed"
   - `|| true` or ignored exit codes in shell scripts hiding real failures
2. **Unsafe fallbacks & defaults**:
   - Fallback values that mask missing config, failed network/IO calls, or parse errors
   - `curl` without `-f` (`--fail`) saving HTTP error pages as valid payloads
   - Silently skipping invalid items instead of failing or logging loudly
3. **Destructive ordering & partial state**:
   - Deleting or overwriting existing files/data *before* the replacement download/build/write succeeds
   - Non-atomic writes or temp files leaked on failure
4. **Ignored results & unchecked assumptions**:
   - Unchecked return values, unhandled promise rejections, or unawaited async calls
   - Error logs that omit actionable context (what failed, which input/path, underlying error)

## Procedure

1. Scan the target diff or files for every error boundary, `try`/`catch`, `if err`, fallback expression, subprocess call, and file/network mutation.
2. Trace what happens to callers and on-disk state when each operation fails halfway.
3. Report only concrete failure paths with:
   - Exact `file:line` reference
   - What fails silently and what corrupted/misleading state results
   - Concrete fix to fail fast, propagate cleanly, or recover safely
