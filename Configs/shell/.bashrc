export EDITOR=hx
export VISUAL=hx

case ":$PATH:" in
    *":$HOME/.local/bin:"*) ;;
    *) export PATH="$HOME/.local/bin:$PATH" ;;
esac

if [ -f "$HOME/.cargo/env" ]; then
    # shellcheck source=/dev/null
    . "$HOME/.cargo/env"
fi

if command -v starship >/dev/null 2>&1; then
    eval "$(starship init bash)"
fi

if command -v zoxide >/dev/null 2>&1; then
    eval "$(zoxide init bash)"
fi

if command -v worktree-bin >/dev/null 2>&1; then
    eval "$(worktree-bin init bash)"
fi

export NVM_DIR="$HOME/.nvm"
if [ -s "$NVM_DIR/nvm.sh" ]; then
    # shellcheck source=/dev/null
    . "$NVM_DIR/nvm.sh"
fi
if [ -s "$NVM_DIR/bash_completion" ]; then
    # shellcheck source=/dev/null
    . "$NVM_DIR/bash_completion"
fi

if [ -f "$HOME/.config/shell/functions.sh" ]; then
    # shellcheck source=/dev/null
    . "$HOME/.config/shell/functions.sh"
fi

# Machine-specific overrides (untracked)
if [ -f "$HOME/.bashrc.local" ]; then
    # shellcheck source=/dev/null
    . "$HOME/.bashrc.local"
fi
