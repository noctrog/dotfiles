# My personal dotfiles

These are the configs for my programs: helix, starship, uv, hunkdiff, lazygit, Ghostty, cmux, worktree, ...

The shared UI theme is managed by `environment.sh`. The default is Catppuccin Mocha.

## Installation

Just run:

```bash
git clone https://github.com/noctrog/dotfiles .dotfiles
cd .dotfiles && ./environment.sh
```

The installation sets up Rust, installs the CLI tools, downloads the latest Helix, hunkdiff, and lazygit binaries for the current platform, installs herdr, Claude Code, nvm with the latest Node.js LTS, and the Codex CLI (through npm), installs `gh` if it is missing and configures git to use it as the GitHub credential helper, and links the dotfiles with Tuckr. On macOS, it also installs Ghostty and cmux with Homebrew. It might take a few minutes.

You can also run the install mode explicitly:

```bash
./environment.sh install
```

## Shell overrides

`.bashrc` and `.zshrc` are symlinked directly from `Configs/shell/` and kept machine-independent. Put machine-specific paths or tool initializers (such as Homebrew SDKs or local CLI tools) in `~/.bashrc.local` or `~/.zshrc.local`; both files are sourced automatically when present.

## Updating

To update the installed tools later, run:

```bash
cd .dotfiles && ./environment.sh update
```

The update mode refreshes Rust, cargo-installed tools, Starship, the latest Helix release, the latest hunkdiff release, the latest lazygit release, herdr, Claude Code, nvm, Node.js LTS, and the Codex CLI. On macOS, it also upgrades the Ghostty and cmux Homebrew casks.

Individual binary tools can be updated separately:

```bash
./environment.sh update-helix
./environment.sh update-hunkdiff
./environment.sh update-lazygit
./environment.sh update-ghostty
./environment.sh update-cmux
```

Ghostty and cmux are macOS-only in this script. cmux uses the `manaflow-ai/cmux` Homebrew tap before installing the `cmux` cask. The cmux CLI is linked into `~/.local/bin/cmux` when the app provides it.

## Themes

Set a shared theme across Ghostty, cmux, Helix, and Starship:

```bash
./environment.sh theme catppuccin-mocha
```

Supported themes:

```bash
./environment.sh theme-list
```

The current theme is recorded in `.theme`, so future `install` and `update` runs keep using the selected theme. cmux shares the Ghostty config.

## Other commands

Preview an install or update without changing files:

```bash
./environment.sh update --dry-run
```

Remove old extracted Helix, hunkdiff, lazygit, and Linux `gh` versions while keeping the recorded current versions:

```bash
./environment.sh cleanup
```

Show all available commands:

```bash
./environment.sh --help
```

The script records installed binary versions under `~/.local/share/.dotfiles-tool-versions` so repeated updates can skip tools that are already current.
