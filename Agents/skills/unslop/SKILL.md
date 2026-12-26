---
name: unslop
description: >-
  Strip AI-generated bloat, redundant comments, unnecessary defensive boilerplate, and filler prose
  from code, PR descriptions, commit messages, and documentation. Use when tightening code quality or writing.
---

# Unslop

Remove noise so only high-signal code and writing remain.

## In Code

- **Delete narrator comments** that just restate the next line (`// increment counter`, `# loop over items`). Keep comments that explain *why* (non-obvious invariants, workarounds, external constraints).
- **Remove defensive bloat** for states that cannot happen given existing types/invariants, and strip speculative "just in case" config knobs or unused extension hooks.
- **Trim redundant wrappers** (pass-through functions, single-implementation interfaces, unnecessary temporary variables).
- **Check error messages and logs** for vague boilerplate; make them short and specific.

## In Prose (Docs, PRs, Commits, Reviews)

- Cut throat-clearing intros, filler transitions, and marketing/AI buzzwords ("robust", "comprehensive", "seamlessly", "leverage", "delve").
- Replace vague claims with concrete facts, file paths, and observed outputs.
- Use short sentences and flat structure; do not repeat the same summary three ways.

## Procedure

1. Inspect the target diff, files, or text.
2. Remove bloat while keeping all behavior, safety checks for real boundaries, and genuinely useful context intact.
3. If code was modified, re-run lint/typecheck/tests to confirm nothing broke.
