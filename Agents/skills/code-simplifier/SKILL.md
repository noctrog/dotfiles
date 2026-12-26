---
name: code-simplifier
description: >-
  Simplify and refine recently modified or targeted code for clarity, flat control flow, and
  maintainability while strictly preserving behavior. Use after implementing a feature/fix or
  when the user asks to simplify or clean up code.
---

# Code Simplifier

Make code easier to read and maintain **without changing what it does**.

## Principles

1. **Preserve behavior strictly.** All public APIs, outputs, edge cases, and error semantics must remain identical.
2. **Stay scoped.** Focus on the files or diff the user targeted (or recently modified files)—do not rewrite unrelated modules.
3. **Favor clarity over cleverness.**
   - Flatten deep nesting with early returns / guard clauses.
   - Replace convoluted one-liners or nested ternaries with clear, readable statements.
   - Inline one-off wrappers or single-use abstractions that add indirection without clarity.
   - Remove dead branches, unused variables/imports, and duplicated logic.
   - Use direct, self-explanatory names matching project conventions.
4. **Keep abstractions honest.** Only extract a helper when it removes real duplication or clarifies a distinct conceptual step.

## Procedure

1. Read the target diff or files and identify concrete readability/complexity issues.
2. Verify what tests or checks cover this code before editing.
3. Apply focused simplifications in small, clear edits.
4. Re-run tests, typecheckers, and linters to prove behavior is unchanged.
5. Summarize concisely what was simplified and why.
