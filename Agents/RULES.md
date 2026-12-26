# Global Engineering Rules

- **Fix root causes, not symptoms.** Understand why something failed before patching it.
- **Prove it works.** Run real commands, tests, linters, or typecheckers after your final edit. Never claim success from memory or partial checks.
- **Never swallow errors silently.** Surface failures clearly; do not add empty catch blocks or fallback values that hide broken state.
- **Keep diffs tight.** Stay scoped to the user's request. Avoid unrelated formatting churn or drive-by refactors.
- **Prefer clarity over cleverness.** Favor flat control flow, direct code, and clear names over premature abstractions or wrapper layers.
- **Skip filler.** Keep code comments focused on *why* (non-obvious invariants or constraints), not *what*. Keep explanations concise and concrete.
- **Respect local tooling.** Use project conventions and fast CLI tools when available (`rg`, `fd`, `uv`, `ruff`, `ty`, `git`).
