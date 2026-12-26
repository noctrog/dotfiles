---
name: architect
description: >-
  Design or redesign module boundaries, data flow, and state ownership before writing cross-cutting code.
  Use when planning an architectural refactor, adding a significant subsystem, or untangling coupled code.
---

# Architect

Settle structure, boundaries, and trade-offs *before* editing files across a codebase.

## Procedure

1. **Understand the current shape first.** Read the relevant code and constraints before designing. Identify what is actually painful today (coupling, duplicated state, unclear ownership, hard-to-test boundaries).
2. **State the invariants and non-goals.** Write down what must remain true (API compatibility, performance, persistence format, failure semantics) and what is explicitly out of scope.
3. **Propose 2–3 genuinely distinct designs.** Do not present strawmen. For each option, specify:
   - Module/file boundaries and responsibilities
   - Single source of truth for each piece of state
   - Data flow and error-handling boundary
   - Migration / blast radius and reversibility
4. **Evaluate trade-offs honestly.** Compare complexity, coupling, testability, and implementation risk. Favor designs that eliminate entire classes of invalid states over designs that add more runtime checks.
5. **Recommend one design and define the migration steps.** Provide a clear, incremental sequence of edits (ideally keeping tests green at each step) and confirm with the user before making large cross-cutting changes.

## Guardrails

- Do not invent abstractions for hypothetical future requirements.
- Minimize shared mutable state and push side effects to the edges.
- If a simpler refactor achieves 90% of the benefit with far less risk, call it out explicitly.
