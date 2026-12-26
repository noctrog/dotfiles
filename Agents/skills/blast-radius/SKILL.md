---
name: blast-radius
description: >-
  Analyze the full downstream impact of a proposed or completed code change before merging or refactoring.
  Use when changing shared functions, types, APIs, schemas, configs, or core behavior to uncover hidden callers and regressions.
---

# Blast Radius

Trace everything a change can break—beyond the files directly touched in the diff.

## Procedure

1. **Inventory every changed contract.** Inspect the diff (or planned edit) and list all modified:
   - Function signatures, return types, defaults, and error semantics
   - Data structures, serialization formats, DB schemas, and config keys
   - Side effects, execution order, environment variables, and file paths
2. **Search exhaustively across the repository.** Use `rg` to find *every* caller, importer, test, script, config file, and doc referencing each changed symbol or contract—including dynamic/string references (CLI flags, JSON keys, env vars, reflection).
3. **Trace second-order effects.** For each caller or consumer, check whether it relies on:
   - Implicit invariants (ordering, non-nullability, idempotency, error types)
   - Cached/persisted state written by an older version
   - Cross-platform or environment-specific behavior
4. **Verify assumptions with real checks.** Run typecheckers, tests, and linters covering impacted areas. Do not mark a caller "safe" by assumption if you didn't read it.

## Output Format

Group findings by risk:
- **Broken / must update**: Exact `file:line` references that will fail or misbehave.
- **Subtle risk / needs verification**: Callers relying on implicit invariants or lacking test coverage.
- **Verified safe**: Briefly list checked call sites and the commands run to verify them.
