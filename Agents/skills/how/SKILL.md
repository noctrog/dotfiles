---
name: how
description: >-
  Trace and explain how an existing subsystem, code path, or feature actually works end-to-end.
  Use before refactoring unfamiliar code or when the user asks how something works, where state lives,
  or how components connect.
---

# How (Codebase Tracing)

Build an accurate, evidence-backed mental model of how a subsystem works before proposing changes.

## Procedure

1. **Locate the real entry points.** Use search (`rg`, `fd`) to find where execution starts (CLI command, HTTP route, event handler, hook, config loader). Do not guess from filenames alone.
2. **Trace the actual execution path.** Read every file along the path from input to side effects:
   - Inputs, parsing, and validation
   - State ownership and mutations (where data is created, transformed, persisted)
   - External boundaries (files, network, databases, subprocesses, IPC)
   - Error paths and invariants
3. **Map hidden coupling.** Note implicit assumptions: ordering dependencies, global/shared state, environment variables, config files, and cross-module contracts.
4. **Separate fact from inference.** Cite exact `file:line` references for every claim. If a branch or runtime behavior was not directly observed in code, say so explicitly.

## Output Format

- **Overview**: 2–4 sentence summary of the subsystem's responsibility and data flow.
- **Execution flow**: Ordered walkthrough with exact `file:line` references.
- **State & boundaries**: Where state lives and what external systems/files it touches.
- **Gotchas / coupling**: Non-obvious invariants, edge cases, or traps a refactor must respect.
