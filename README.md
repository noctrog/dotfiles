# My personal dotfiles

These are the configs for my programs: helix, git, starship, uv, ruff, ty, hunkdiff, lazygit, fzf, jq, direnv, ripgrep, fd, bat, delta, Ghostty, worktree, ...

The shared UI theme is managed by `environment.sh`. The default is Catppuccin Mocha.

## Installation

Just run:

```bash
git clone https://github.com/noctrog/dotfiles .dotfiles
cd .dotfiles && ./environment.sh
```

The installation sets up:
- `uv` plus Python tooling (`ruff`, `ty`) for Helix
- Rust and `cargo-binstall` (installing official crate release binaries where available, with `quick-install` disabled, and falling back to `cargo install --locked`) for `du-dust`, `zoxide`, `cargo-cache`, `viu`, `tuckr`, `worktree`, `ripgrep`, `fd-find`, `bat`, and `git-delta`
- Prebuilt GitHub release binaries for Helix, hunkdiff, lazygit, fzf, jq, and direnv
- `gh` (configuring `~/.gitconfig.local` to use it as the GitHub credential helper)
- The `ai` tools group (enabled by default; opt out with `--without-ai`)
- Ghostty via Homebrew on macOS
- Dotfile symlinks via Tuckr (`git`, `helix`, `shell`, `starship`, plus `ghostty` on macOS)

You can also run the install mode explicitly, or opt out of the `ai` group:

```bash
./environment.sh install
./environment.sh install --without-ai
```

## AI tools group

The `ai` group installs everything locally into your user directories (no global root/system npm installs):

- **nvm + Node.js LTS (`npm`)** into `~/.nvm`
- **Claude Code** (`@anthropic-ai/claude-code`) via `nvm` `npm`
- **Codex CLI** (`@openai/codex`) via `nvm` `npm`
- **Antigravity CLI (`agy`)** into `~/.local/bin/agy` via the official native binary installer (not distributed on npm; auto-updates in the background)
- **Paseo (`paseo.sh`)**: on macOS, installs/uses Paseo Desktop (`/Applications/Paseo.app`) via Homebrew cask and symlinks `~/.local/bin/paseo`; on Linux, installs `@getpaseo/cli` locally via `nvm` `npm`
- **Curated agent rules & skills (`Agents/`)**: harness-agnostic engineering rules (`Agents/RULES.md`) and 9 workflow skills (`how`, `architect`, `blast-radius`, `interrogate`, `silent-failure-hunter`, `systematic-debugging`, `code-simplifier`, `unslop`, `verification-before-completion`), symlinked individually into Claude Code (`~/.claude/`), Codex (`~/.codex/` + `~/.agents/skills/`), and Antigravity (`~/.gemini/config/`) without touching Paseo's or other existing skills

The `ai` group is enabled by default in `install` and `update`. You can opt out or manage it independently:

```bash
./environment.sh install --without-ai   # or --no-ai / WITH_AI=0
./environment.sh update --without-ai
./environment.sh install-ai             # opt in / install only the AI group
./environment.sh update-ai              # update only the AI group
./environment.sh sync-ai                # re-sync only agent rules and skills
```

## Local overrides

`.bashrc`, `.zshrc`, `.gitconfig`, and `~/.config/git/ignore` are symlinked directly from `Configs/` and kept machine-independent:
- Put machine-specific shell paths or initializers in `~/.bashrc.local` or `~/.zshrc.local` (sourced automatically when present).
- Put personal git identity (`[user]`) and machine-specific git settings/credentials in `~/.gitconfig.local` (included automatically by `.gitconfig`).
- Global git ignores (`.DS_Store`, swap files, `.direnv/`) live in `Configs/git/.config/git/ignore`.

## Updating

To update the installed tools later, run:

```bash
cd .dotfiles && ./environment.sh update
```

The update mode refreshes `uv` and Python tools, Rust and cargo-installed tools, Starship, the prebuilt binary tools, and the `ai` tools group (unless `--without-ai` is passed). On macOS, it also upgrades the Ghostty Homebrew cask.

Individual tools and groups can be updated separately:

```bash
./environment.sh update-ai
./environment.sh update-helix
./environment.sh update-hunkdiff
./environment.sh update-lazygit
./environment.sh update-fzf
./environment.sh update-jq
./environment.sh update-direnv
./environment.sh update-ghostty
```

Ghostty is macOS-only in this script.

## Themes

Set a shared theme across Ghostty, Helix, and Starship:

```bash
./environment.sh theme catppuccin-mocha
```

Supported themes:

```bash
./environment.sh theme-list
```

The current theme is recorded in `.theme`, so future `install` and `update` runs keep using the selected theme.

## Other commands

Check installed tools, dotfile symlinks, and agent rules/skills (respects `--without-ai`):

```bash
./environment.sh doctor
./environment.sh doctor --without-ai
```

Preview an install or update without changing files:

```bash
./environment.sh update --dry-run
```

Remove old extracted Helix, hunkdiff, lazygit, fzf, jq, direnv, and Linux `gh` versions while keeping the recorded current versions:

```bash
./environment.sh cleanup
```

Show all available commands:

```bash
./environment.sh --help
```

The script records installed binary versions under `~/.local/share/.dotfiles-tool-versions` so repeated updates can skip tools that are already current.
