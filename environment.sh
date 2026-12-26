#!/bin/bash

set -euo pipefail

export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$PATH"

DRY_RUN=0
WITH_AI="${WITH_AI:-1}"
MODE="install"
THEME_NAME=""
DOTFILES_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
THEME_FILE="$DOTFILES_DIR/.theme"
DEFAULT_THEME="catppuccin-mocha"
VERSION_DIR="$HOME/.local/share/.dotfiles-tool-versions"
CARGO_PACKAGES=(du-dust zoxide cargo-cache viu tuckr worktree ripgrep fd-find bat git-delta)
UV_TOOLS=(ruff ty)

usage() {
    cat <<EOF
Usage: $0 [install|update|install-ai|update-ai|sync-ai|doctor|update-helix|update-hunkdiff|update-lazygit|update-fzf|update-jq|update-direnv|update-ghostty|theme|theme-list|cleanup] [theme-name] [--with-ai|--without-ai|--no-ai] [--dry-run]

Commands:
  install          Install the full development environment. This is the default.
  update           Update the full development environment.
  install-ai       Install only the AI tools group (nvm/npm, Claude Code, Codex, agy, Paseo, skills/rules).
  update-ai        Update only the AI tools group (nvm/npm, Claude Code, Codex, agy, Paseo, skills/rules).
  sync-ai          Sync curated agent skills and global rules to Claude Code, Codex, and agy.
  doctor           Verify installed tools, dotfile symlinks, and agent customizations.
  update-helix     Update only Helix.
  update-hunkdiff  Update only hunkdiff.
  update-lazygit   Update only lazygit.
  update-fzf       Update only fzf.
  update-jq        Update only jq.
  update-direnv    Update only direnv.
  update-ghostty   Update only Ghostty on macOS.
  theme NAME       Set the shared UI theme and sync dotfiles.
  theme-list       List supported shared UI themes.
  cleanup          Remove old extracted binary tool versions.

Options:
  --with-ai        Include the AI tools group during install/update (default).
  --without-ai     Skip the AI tools group during install/update.
  --no-ai          Alias for --without-ai.
  --dry-run        Print the actions without changing files.
  -h, --help       Show this help.

Supported themes:
  catppuccin-mocha
  gruvbox-dark
  gruvbox-light
  tokyonight-dark
EOF
}

parse_args() {
    mode_set=0

    while [ "$#" -gt 0 ]; do
        arg="$1"

        case "$arg" in
            --dry-run)
                DRY_RUN=1
                ;;
            --with-ai)
                WITH_AI=1
                ;;
            --without-ai|--no-ai)
                WITH_AI=0
                ;;
            -h|--help|help)
                usage
                exit 0
                ;;
            install|update|install-ai|update-ai|sync-ai|doctor|update-helix|update-hunkdiff|update-lazygit|update-fzf|update-jq|update-direnv|update-ghostty|theme-list|cleanup)
                if [ "$mode_set" -eq 1 ]; then
                    usage
                    exit 1
                fi

                MODE="$arg"
                mode_set=1
                ;;
            theme)
                if [ "$mode_set" -eq 1 ]; then
                    usage
                    exit 1
                fi

                MODE="$arg"
                mode_set=1
                shift

                if [ "$#" -eq 0 ] || [ "${1#-}" != "$1" ]; then
                    echo "Missing theme name."
                    usage
                    exit 1
                fi

                THEME_NAME="$1"
                ;;
            *)
                usage
                exit 1
                ;;
        esac

        shift
    done
}

run() {
    if [ "$DRY_RUN" -eq 1 ]; then
        printf '+'
        printf ' %q' "$@"
        printf '\n'
    else
        "$@"
    fi
}

ensure_local_dirs() {
    run mkdir -p "$HOME/.local/bin" "$HOME/.local/share" "$VERSION_DIR"
}

ensure_dotfile_target_dirs() {
    run mkdir -p "$HOME/.config" "$HOME/.config/git" "$HOME/.local/bin"
}

is_managed_by_dotfiles() {
    target="$1"
    [ -L "$target" ] || return 1

    link_dest=$(readlink "$target") || return 1
    case "$link_dest" in
        "$DOTFILES_DIR"/*) return 0 ;;
        *) return 1 ;;
    esac
}

append_line_once() {
    file="$1"
    line="$2"

    if [ "$DRY_RUN" -eq 1 ]; then
        if [ -f "$file" ] && grep -Fqx "$line" "$file"; then
            echo "Already configured in $file: $line"
        else
            echo "Would append to $file: $line"
        fi
        return
    fi

    mkdir -p "$(dirname "$file")"
    touch "$file"

    if ! grep -Fqx "$line" "$file"; then
        echo "$line" >> "$file"
    fi
}

installed_version() {
    tool="$1"
    version_file="$VERSION_DIR/$tool"

    if [ -f "$version_file" ]; then
        cat "$version_file"
    fi
}

write_installed_version() {
    tool="$1"
    version="$2"

    ensure_local_dirs
    if [ "$DRY_RUN" -eq 1 ]; then
        echo "Would record $tool version: $version"
    else
        echo "$version" > "$VERSION_DIR/$tool"
    fi
}

list_themes() {
    cat <<EOF
catppuccin-mocha
gruvbox-dark
gruvbox-light
tokyonight-dark
EOF
}

is_supported_theme() {
    case "$1" in
        catppuccin-mocha|gruvbox-dark|gruvbox-light|tokyonight-dark) return 0 ;;
        *) return 1 ;;
    esac
}

current_theme() {
    if [ -n "$THEME_NAME" ]; then
        echo "$THEME_NAME"
    elif [ -f "$THEME_FILE" ]; then
        sed -n '1p' "$THEME_FILE"
    else
        echo "$DEFAULT_THEME"
    fi
}

theme_ghostty_name() {
    case "$1" in
        catppuccin-mocha) echo "Catppuccin Mocha" ;;
        gruvbox-dark) echo "Gruvbox Dark" ;;
        gruvbox-light) echo "Gruvbox Light" ;;
        tokyonight-dark) echo "TokyoNight Night" ;;
    esac
}

theme_helix_name() {
    case "$1" in
        catppuccin-mocha) echo "catppuccin_mocha" ;;
        gruvbox-dark) echo "gruvbox" ;;
        gruvbox-light) echo "gruvbox_light" ;;
        tokyonight-dark) echo "tokyonight" ;;
    esac
}

theme_starship_palette() {
    case "$1" in
        catppuccin-mocha) echo "catppuccin_mocha" ;;
        gruvbox-dark) echo "gruvbox_dark" ;;
        gruvbox-light) echo "gruvbox_light" ;;
        tokyonight-dark) echo "tokyonight_dark" ;;
    esac
}

replace_toml_value() {
    file="$1"
    key="$2"
    value="$3"
    quote="$4"

    if [ "$DRY_RUN" -eq 1 ]; then
        echo "Would set $key in $file to $value"
        return
    fi

    mkdir -p "$(dirname "$file")"
    touch "$file"

    tmp_file="$(mktemp)"
    if awk -v key="$key" -v value="$value" -v quote="$quote" '
        BEGIN { done = 0; lines = 0 }
        $0 ~ "^" key " = " && done == 0 {
            buf[++lines] = key " = " quote value quote
            done = 1
            next
        }
        { buf[++lines] = $0 }
        END {
            if (done == 0) {
                print key " = " quote value quote
            }
            for (i = 1; i <= lines; i++) {
                print buf[i]
            }
        }
    ' "$file" > "$tmp_file"; then
        cat "$tmp_file" > "$file"
        rm -f "$tmp_file"
    else
        rm -f "$tmp_file"
        return 1
    fi
}

replace_config_value() {
    file="$1"
    key="$2"
    value="$3"

    if [ "$DRY_RUN" -eq 1 ]; then
        echo "Would set $key in $file to $value"
        return
    fi

    mkdir -p "$(dirname "$file")"
    touch "$file"

    tmp_file="$(mktemp)"
    if awk -v key="$key" -v value="$value" '
        $0 ~ "^" key " *= " && done == 0 {
            print key " = " value
            done = 1
            next
        }
        $0 ~ "^" key " *= " {
            next
        }
        { print }
        END {
            if (done == 0) {
                print key " = " value
            }
        }
    ' "$file" > "$tmp_file"; then
        cat "$tmp_file" > "$file"
        rm -f "$tmp_file"
    else
        rm -f "$tmp_file"
        return 1
    fi
}

apply_theme() {
    theme="$1"

    if ! is_supported_theme "$theme"; then
        echo "Unsupported theme: $theme"
        echo "Supported themes:"
        list_themes
        exit 1
    fi

    echo "Applying theme: $theme"

    helix_theme="$(theme_helix_name "$theme")"
    ghostty_theme="$(theme_ghostty_name "$theme")"
    starship_palette="$(theme_starship_palette "$theme")"

    if [ "$DRY_RUN" -eq 1 ]; then
        echo "Would record shared theme: $theme"
    else
        echo "$theme" > "$THEME_FILE"
    fi

    replace_toml_value "$DOTFILES_DIR/Configs/helix/.config/helix/config.toml" "theme" "$helix_theme" '"'
    replace_toml_value "$DOTFILES_DIR/Configs/starship/.config/starship.toml" "palette" "$starship_palette" "'"
    replace_config_value "$DOTFILES_DIR/Configs/ghostty/.config/ghostty/config" "theme" "$ghostty_theme"
}

github_latest_tag() {
    repo="$1"

    # Resolve /releases/latest redirect first to avoid unauthenticated GitHub API rate limits.
    effective_url=$(curl -fsSL -o /dev/null -w '%{url_effective}' "https://github.com/$repo/releases/latest" 2>/dev/null) || effective_url=""
    case "$effective_url" in
        */releases/tag/*)
            tag="${effective_url##*/releases/tag/}"
            tag="${tag%%\?*}"
            tag="${tag%%#*}"
            if [ -n "$tag" ]; then
                echo "$tag"
                return 0
            fi
            ;;
    esac

    # Fallback to the GitHub API (authenticated when GITHUB_TOKEN is set).
    if [ -n "${GITHUB_TOKEN:-}" ]; then
        response=$(curl -fsSL -H "Authorization: Bearer $GITHUB_TOKEN" "https://api.github.com/repos/$repo/releases/latest") || {
            echo "Unable to fetch latest release metadata for $repo" >&2
            return 1
        }
    else
        response=$(curl -fsSL "https://api.github.com/repos/$repo/releases/latest") || {
            echo "Unable to fetch latest release metadata for $repo" >&2
            return 1
        }
    fi

    tag=$(printf '%s\n' "$response" \
        | sed -n 's/.*"tag_name": *"\([^"]*\)".*/\1/p' \
        | head -n 1)

    if [ -z "$tag" ]; then
        echo "Unable to parse latest release tag for $repo" >&2
        return 1
    fi

    echo "$tag"
}

download_and_extract_archive() {
    url="$1"
    extract_path="$2"
    compression="$3"

    ensure_local_dirs

    if [ "$DRY_RUN" -eq 1 ]; then
        echo "Would download: $url"
        echo "Would extract archive into $extract_path"
        return
    fi

    download_path="$(mktemp)"
    if ! curl -fL --progress-bar -o "$download_path" "$url"; then
        rm -f "$download_path"
        echo "Failed to download: $url" >&2
        return 1
    fi

    case "$compression" in
        gz)
            if ! tar xzf "$download_path" -C "$extract_path"; then
                rm -f "$download_path"
                return 1
            fi
            ;;
        xz)
            if ! tar xJf "$download_path" -C "$extract_path"; then
                rm -f "$download_path"
                return 1
            fi
            ;;
        *)
            rm -f "$download_path"
            echo "Unsupported archive compression: $compression" >&2
            return 1
            ;;
    esac

    rm -f "$download_path"
}

download_binary() {
    url="$1"
    dest_path="$2"

    ensure_local_dirs

    if [ "$DRY_RUN" -eq 1 ]; then
        echo "Would download: $url -> $dest_path"
        return
    fi

    tmp_path="$(mktemp)"
    if ! curl -fL --progress-bar -o "$tmp_path" "$url"; then
        rm -f "$tmp_path"
        echo "Failed to download: $url" >&2
        return 1
    fi

    mkdir -p "$(dirname "$dest_path")"
    chmod +x "$tmp_path"
    mv "$tmp_path" "$dest_path"
}

cleanup_matching_dirs() {
    base_dir="$1"
    pattern="$2"
    keep_dir="${3:-}"

    # shellcheck disable=SC2231
    for dir in "$base_dir"/$pattern; do
        [ -e "$dir" ] || continue
        [ -d "$dir" ] || continue

        if [ -n "$keep_dir" ] && [ "$dir" = "$keep_dir" ]; then
            continue
        fi

        run rm -rf "$dir"
    done
}

get_os() {
    case "$(uname -s)" in
        Linux) echo "linux" ;;
        Darwin) echo "macos" ;;
        *) echo "unsupported" ;;
    esac
}

get_helix_arch() {
    case "$(uname -m)" in
        x86_64) echo "x86_64" ;;
        arm64|aarch64) echo "aarch64" ;;
        *) echo "unsupported" ;;
    esac
}

get_hunkdiff_arch() {
    case "$(uname -m)" in
        x86_64) echo "x64" ;;
        arm64|aarch64) echo "arm64" ;;
        *) echo "unsupported" ;;
    esac
}

get_hunkdiff_os() {
    case "$(uname -s)" in
        Linux) echo "linux" ;;
        Darwin) echo "darwin" ;;
        *) echo "unsupported" ;;
    esac
}

get_lazygit_arch() {
    case "$(uname -m)" in
        x86_64) echo "x86_64" ;;
        arm64|aarch64) echo "arm64" ;;
        *) echo "unsupported" ;;
    esac
}

get_lazygit_os() {
    case "$(uname -s)" in
        Linux) echo "linux" ;;
        Darwin) echo "darwin" ;;
        *) echo "unsupported" ;;
    esac
}

get_darwin_or_linux_os() {
    case "$(uname -s)" in
        Linux) echo "linux" ;;
        Darwin) echo "darwin" ;;
        *) echo "unsupported" ;;
    esac
}

get_amd64_or_arm64_arch() {
    case "$(uname -m)" in
        x86_64) echo "amd64" ;;
        arm64|aarch64) echo "arm64" ;;
        *) echo "unsupported" ;;
    esac
}

get_gh_arch() {
    get_amd64_or_arm64_arch
}

require_supported_platform() {
    tool="$1"
    os="$2"
    arch="$3"

    if [ "$arch" = "unsupported" ] || [ "$os" = "unsupported" ]; then
        echo "Unsupported platform for $tool: $(uname -s) $(uname -m)"
        exit 1
    fi
}

is_macos() {
    [ "$(uname -s)" = "Darwin" ]
}

ensure_homebrew() {
    if ! is_macos; then
        return
    fi

    if ! command -v brew >/dev/null 2>&1; then
        echo "Homebrew is required to install macOS apps and packages."
        echo "Install Homebrew first: https://brew.sh/"
        exit 1
    fi
}

brew_cask_installed() {
    cask="$1"
    brew list --cask "$cask" >/dev/null 2>&1
}

brew_cask_outdated() {
    cask="$1"
    brew outdated --cask --quiet | grep -Fxq "$cask"
}

install_or_update_homebrew_cask() {
    cask="$1"

    if ! is_macos; then
        echo "Skipping $cask: macOS only"
        return
    fi

    if [ "$DRY_RUN" -eq 1 ]; then
        echo "Would install/update Homebrew cask: $cask"
        return
    fi

    ensure_homebrew

    if brew_cask_installed "$cask"; then
        if brew_cask_outdated "$cask"; then
            brew upgrade --cask "$cask"
        else
            echo "$cask already up to date"
        fi
    else
        brew install --cask "$cask"
    fi
}

install_or_update_ghostty() {
    install_or_update_homebrew_cask "ghostty"
}

install_or_update_uv() {
    if [ "$DRY_RUN" -eq 1 ]; then
        if command -v uv >/dev/null 2>&1; then
            echo "Would update uv"
        else
            echo "Would install uv"
        fi
        return
    fi

    if command -v uv >/dev/null 2>&1; then
        uv self update || curl -LsSf https://astral.sh/uv/install.sh | sh
    else
        touch "$HOME/.profile"
        curl -LsSf https://astral.sh/uv/install.sh | sh
    fi
}

install_or_update_uv_tools() {
    if [ "$DRY_RUN" -eq 1 ]; then
        echo "Would install/update uv tools: ${UV_TOOLS[*]}"
        return
    fi

    for tool in "${UV_TOOLS[@]}"; do
        uv tool install --upgrade "$tool"
    done
}

install_or_update_rust_toolchain() {
    if [ "$DRY_RUN" -eq 1 ]; then
        if command -v rustup >/dev/null 2>&1; then
            echo "Would update Rust toolchain"
        else
            echo "Would install Rust toolchain"
        fi
        return
    fi

    if command -v rustup >/dev/null 2>&1; then
        rustup update
    else
        curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
    fi

    # shellcheck source=/dev/null
    . "$HOME/.cargo/env"
}

install_or_update_cargo_binstall() {
    if [ "$DRY_RUN" -eq 1 ]; then
        if command -v cargo-binstall >/dev/null 2>&1; then
            echo "Would update cargo-binstall (excluding quick-install)"
        else
            echo "Would install cargo-binstall from official GitHub release"
        fi
        return
    fi

    if command -v cargo-binstall >/dev/null 2>&1; then
        cargo binstall --no-confirm --disable-strategies quick-install cargo-binstall
    else
        curl -L --proto '=https' --tlsv1.2 -sSf \
            https://raw.githubusercontent.com/cargo-bins/cargo-binstall/main/install-from-binstall-release.sh \
            | bash
    fi
}

install_or_update_rust_programs() {
    if [ "$DRY_RUN" -eq 1 ]; then
        install_or_update_cargo_binstall
        echo "Would install/update cargo packages with cargo-binstall (excluding quick-install): ${CARGO_PACKAGES[*]}"
        echo "Would clean cargo cache"
        return
    fi

    # shellcheck source=/dev/null
    . "$HOME/.cargo/env"

    install_or_update_cargo_binstall
    cargo binstall --no-confirm --locked --disable-strategies quick-install "${CARGO_PACKAGES[@]}"

    cargo cache --autoclean
}

install_or_update_starship() {
    ensure_local_dirs

    if [ "$DRY_RUN" -eq 1 ]; then
        echo "Would install/update Starship into $HOME/.local/bin"
        return
    fi

    curl -fsSL https://starship.rs/install.sh | sh -s -- -b "$HOME/.local/bin" -y
}

install_or_update_helix() {
    arch=$(get_helix_arch)
    os=$(get_os)
    require_supported_platform "Helix" "$os" "$arch"

    if [ "$DRY_RUN" -eq 1 ]; then
        echo "Would fetch latest Helix release from helix-editor/helix"
        echo "Would download: https://github.com/helix-editor/helix/releases/download/<latest>/helix-<latest>-${arch}-${os}.tar.xz"
        echo "Would install Helix into $HOME/.local/share/helix-<latest>-$arch-$os"
        echo "Would write $HOME/.local/bin/hx with HELIX_RUNTIME"
        return
    fi

    helix_version=$(github_latest_tag "helix-editor/helix")
    current_version=$(installed_version "helix")
    archive_base="helix-${helix_version}-${arch}-${os}"
    extract_path="$HOME/.local/share"
    install_dir="$extract_path/$archive_base"

    if [ "$current_version" = "$helix_version" ] && [ -x "$HOME/.local/bin/hx" ]; then
        echo "Helix already up to date: $helix_version"
        return
    fi

    archive_name="$archive_base.tar.xz"
    url="https://github.com/helix-editor/helix/releases/download/$helix_version/$archive_name"

    ensure_local_dirs
    staging_dir="$(mktemp -d "$extract_path/.helix-stage.XXXXXX")"
    if ! download_and_extract_archive "$url" "$staging_dir" "xz" || [ ! -x "$staging_dir/$archive_base/hx" ]; then
        rm -rf "$staging_dir"
        echo "Failed to stage Helix $helix_version" >&2
        return 1
    fi

    rm -rf "$install_dir"
    mv "$staging_dir/$archive_base" "$install_dir"
    rm -rf "$staging_dir"

    rm -f "$HOME/.local/bin/hx"
    cat > "$HOME/.local/bin/hx" <<EOF
#!/bin/sh
export HELIX_RUNTIME="$install_dir/runtime"
exec "$install_dir/hx" "\$@"
EOF
    chmod +x "$HOME/.local/bin/hx"

    cleanup_matching_dirs "$extract_path" "helix-*-$arch-$os" "$install_dir"
    write_installed_version "helix" "$helix_version"
}

install_or_update_hunkdiff() {
    arch=$(get_hunkdiff_arch)
    os=$(get_hunkdiff_os)
    require_supported_platform "Hunk" "$os" "$arch"

    if [ "$DRY_RUN" -eq 1 ]; then
        echo "Would fetch latest hunkdiff release from modem-dev/hunk"
        echo "Would download: https://github.com/modem-dev/hunk/releases/download/<latest>/hunkdiff-${os}-${arch}.tar.gz"
        echo "Would install hunkdiff into $HOME/.local/share/hunkdiff-<latest>-$os-$arch"
        echo "Would link $HOME/.local/bin/hunk and $HOME/.local/bin/hunkdiff"
        return
    fi

    hunkdiff_version=$(github_latest_tag "modem-dev/hunk")
    current_version=$(installed_version "hunkdiff")
    archive_base="hunkdiff-${os}-${arch}"
    extract_path="$HOME/.local/share"
    install_dir="$extract_path/hunkdiff-$hunkdiff_version-$os-$arch"

    if [ "$current_version" = "$hunkdiff_version" ] && [ -x "$HOME/.local/bin/hunk" ]; then
        echo "hunkdiff already up to date: $hunkdiff_version"
        return
    fi

    archive_name="$archive_base.tar.gz"
    url="https://github.com/modem-dev/hunk/releases/download/$hunkdiff_version/$archive_name"

    ensure_local_dirs
    staging_dir="$(mktemp -d "$extract_path/.hunkdiff-stage.XXXXXX")"
    if ! download_and_extract_archive "$url" "$staging_dir" "gz" || [ ! -f "$staging_dir/$archive_base/hunk" ]; then
        rm -rf "$staging_dir"
        echo "Failed to stage hunkdiff $hunkdiff_version" >&2
        return 1
    fi

    rm -rf "$install_dir"
    mv "$staging_dir/$archive_base" "$install_dir"
    rm -rf "$staging_dir"

    chmod +x "$install_dir/hunk"
    ln -sf "$install_dir/hunk" "$HOME/.local/bin/hunk"
    ln -sf "$install_dir/hunk" "$HOME/.local/bin/hunkdiff"

    cleanup_matching_dirs "$extract_path" "hunkdiff-*-$os-$arch" "$install_dir"
    write_installed_version "hunkdiff" "$hunkdiff_version"
}

install_or_update_lazygit() {
    arch=$(get_lazygit_arch)
    os=$(get_lazygit_os)
    require_supported_platform "lazygit" "$os" "$arch"

    if [ "$DRY_RUN" -eq 1 ]; then
        echo "Would fetch latest lazygit release from jesseduffield/lazygit"
        echo "Would download: https://github.com/jesseduffield/lazygit/releases/download/<latest>/lazygit_<version>_${os}_${arch}.tar.gz"
        echo "Would install lazygit into $HOME/.local/share/lazygit-<latest>-$os-$arch"
        echo "Would link $HOME/.local/bin/lazygit"
        return
    fi

    lazygit_tag=$(github_latest_tag "jesseduffield/lazygit")
    lazygit_version="${lazygit_tag#v}"
    current_version=$(installed_version "lazygit")
    extract_path="$HOME/.local/share"
    install_dir="$extract_path/lazygit-$lazygit_tag-$os-$arch"

    if [ "$current_version" = "$lazygit_tag" ] && [ -x "$HOME/.local/bin/lazygit" ]; then
        echo "lazygit already up to date: $lazygit_tag"
        return
    fi

    archive_name="lazygit_${lazygit_version}_${os}_${arch}.tar.gz"
    url="https://github.com/jesseduffield/lazygit/releases/download/$lazygit_tag/$archive_name"

    ensure_local_dirs
    staging_dir="$(mktemp -d "$extract_path/.lazygit-stage.XXXXXX")"
    if ! download_and_extract_archive "$url" "$staging_dir" "gz" || [ ! -f "$staging_dir/lazygit" ]; then
        rm -rf "$staging_dir"
        echo "Failed to stage lazygit $lazygit_tag" >&2
        return 1
    fi

    chmod +x "$staging_dir/lazygit"
    rm -rf "$install_dir"
    mv "$staging_dir" "$install_dir"

    ln -sf "$install_dir/lazygit" "$HOME/.local/bin/lazygit"

    cleanup_matching_dirs "$extract_path" "lazygit-*-$os-$arch" "$install_dir"
    write_installed_version "lazygit" "$lazygit_tag"
}

install_or_update_fzf() {
    arch=$(get_amd64_or_arm64_arch)
    os=$(get_darwin_or_linux_os)
    require_supported_platform "fzf" "$os" "$arch"

    if [ "$DRY_RUN" -eq 1 ]; then
        echo "Would fetch latest fzf release from junegunn/fzf"
        echo "Would download: https://github.com/junegunn/fzf/releases/download/<latest>/fzf-<version>-${os}_${arch}.tar.gz"
        echo "Would install fzf into $HOME/.local/share/fzf-<latest>-$os-$arch"
        echo "Would link $HOME/.local/bin/fzf"
        return
    fi

    fzf_tag=$(github_latest_tag "junegunn/fzf")
    fzf_version="${fzf_tag#v}"
    current_version=$(installed_version "fzf")
    extract_path="$HOME/.local/share"
    install_dir="$extract_path/fzf-$fzf_tag-$os-$arch"

    if [ "$current_version" = "$fzf_tag" ] && [ -x "$HOME/.local/bin/fzf" ]; then
        echo "fzf already up to date: $fzf_tag"
        return
    fi

    archive_name="fzf-${fzf_version}-${os}_${arch}.tar.gz"
    url="https://github.com/junegunn/fzf/releases/download/$fzf_tag/$archive_name"

    ensure_local_dirs
    staging_dir="$(mktemp -d "$extract_path/.fzf-stage.XXXXXX")"
    if ! download_and_extract_archive "$url" "$staging_dir" "gz" || [ ! -f "$staging_dir/fzf" ]; then
        rm -rf "$staging_dir"
        echo "Failed to stage fzf $fzf_tag" >&2
        return 1
    fi

    chmod +x "$staging_dir/fzf"
    rm -rf "$install_dir"
    mv "$staging_dir" "$install_dir"

    ln -sf "$install_dir/fzf" "$HOME/.local/bin/fzf"

    cleanup_matching_dirs "$extract_path" "fzf-*-$os-$arch" "$install_dir"
    write_installed_version "fzf" "$fzf_tag"
}

install_or_update_jq() {
    arch=$(get_amd64_or_arm64_arch)
    os=$(get_os)
    require_supported_platform "jq" "$os" "$arch"

    if [ "$DRY_RUN" -eq 1 ]; then
        echo "Would fetch latest jq release from jqlang/jq"
        echo "Would download: https://github.com/jqlang/jq/releases/download/<latest>/jq-${os}-${arch}"
        echo "Would install jq into $HOME/.local/share/jq-<latest>-$os-$arch"
        echo "Would link $HOME/.local/bin/jq"
        return
    fi

    jq_tag=$(github_latest_tag "jqlang/jq")
    current_version=$(installed_version "jq")
    extract_path="$HOME/.local/share"
    install_dir="$extract_path/jq-$jq_tag-$os-$arch"

    if [ "$current_version" = "$jq_tag" ] && [ -x "$HOME/.local/bin/jq" ]; then
        echo "jq already up to date: $jq_tag"
        return
    fi

    url="https://github.com/jqlang/jq/releases/download/$jq_tag/jq-${os}-${arch}"

    ensure_local_dirs
    staging_dir="$(mktemp -d "$extract_path/.jq-stage.XXXXXX")"
    if ! download_binary "$url" "$staging_dir/jq"; then
        rm -rf "$staging_dir"
        echo "Failed to stage jq $jq_tag" >&2
        return 1
    fi

    rm -rf "$install_dir"
    mv "$staging_dir" "$install_dir"

    ln -sf "$install_dir/jq" "$HOME/.local/bin/jq"

    cleanup_matching_dirs "$extract_path" "jq-*-$os-$arch" "$install_dir"
    write_installed_version "jq" "$jq_tag"
}

install_or_update_direnv() {
    arch=$(get_amd64_or_arm64_arch)
    os=$(get_darwin_or_linux_os)
    require_supported_platform "direnv" "$os" "$arch"

    if [ "$DRY_RUN" -eq 1 ]; then
        echo "Would fetch latest direnv release from direnv/direnv"
        echo "Would download: https://github.com/direnv/direnv/releases/download/<latest>/direnv.${os}-${arch}"
        echo "Would install direnv into $HOME/.local/share/direnv-<latest>-$os-$arch"
        echo "Would link $HOME/.local/bin/direnv"
        return
    fi

    direnv_tag=$(github_latest_tag "direnv/direnv")
    current_version=$(installed_version "direnv")
    extract_path="$HOME/.local/share"
    install_dir="$extract_path/direnv-$direnv_tag-$os-$arch"

    if [ "$current_version" = "$direnv_tag" ] && [ -x "$HOME/.local/bin/direnv" ]; then
        echo "direnv already up to date: $direnv_tag"
        return
    fi

    url="https://github.com/direnv/direnv/releases/download/$direnv_tag/direnv.${os}-${arch}"

    ensure_local_dirs
    staging_dir="$(mktemp -d "$extract_path/.direnv-stage.XXXXXX")"
    if ! download_binary "$url" "$staging_dir/direnv"; then
        rm -rf "$staging_dir"
        echo "Failed to stage direnv $direnv_tag" >&2
        return 1
    fi

    rm -rf "$install_dir"
    mv "$staging_dir" "$install_dir"

    ln -sf "$install_dir/direnv" "$HOME/.local/bin/direnv"

    cleanup_matching_dirs "$extract_path" "direnv-*-$os-$arch" "$install_dir"
    write_installed_version "direnv" "$direnv_tag"
}

# gh supports multiple accounts per host since 2.40.0.
GH_MIN_VERSION="2.40.0"

gh_is_recent() {
    command -v gh >/dev/null 2>&1 || return 1

    version=$(gh --version | sed -n '1s/^gh version \([0-9][0-9.]*\).*/\1/p')
    [ -n "$version" ] || return 1
    [ "$(printf '%s\n%s\n' "$GH_MIN_VERSION" "$version" | sort -V | head -n 1)" = "$GH_MIN_VERSION" ]
}

install_gh() {
    if gh_is_recent; then
        echo "gh already installed: $(command -v gh)"
        return
    fi

    if command -v gh >/dev/null 2>&1; then
        echo "gh at $(command -v gh) is older than $GH_MIN_VERSION; installing a newer one"
    fi

    if is_macos; then
        if [ "$DRY_RUN" -eq 1 ]; then
            echo "Would install gh with Homebrew"
            return
        fi

        ensure_homebrew
        brew install gh
        return
    fi

    arch=$(get_gh_arch)
    os=$(get_os)
    require_supported_platform "gh" "$os" "$arch"

    if [ "$DRY_RUN" -eq 1 ]; then
        echo "Would fetch latest gh release from cli/cli"
        echo "Would download: https://github.com/cli/cli/releases/download/<latest>/gh_<latest>_linux_${arch}.tar.gz"
        echo "Would install gh into $HOME/.local/share/gh_<latest>_linux_$arch"
        echo "Would link $HOME/.local/bin/gh"
        return
    fi

    gh_tag=$(github_latest_tag "cli/cli")
    gh_version="${gh_tag#v}"
    archive_base="gh_${gh_version}_linux_${arch}"
    extract_path="$HOME/.local/share"
    install_dir="$extract_path/$archive_base"
    url="https://github.com/cli/cli/releases/download/$gh_tag/$archive_base.tar.gz"

    ensure_local_dirs
    staging_dir="$(mktemp -d "$extract_path/.gh-stage.XXXXXX")"
    if ! download_and_extract_archive "$url" "$staging_dir" "gz" || [ ! -x "$staging_dir/$archive_base/bin/gh" ]; then
        rm -rf "$staging_dir"
        echo "Failed to stage gh $gh_tag" >&2
        return 1
    fi

    rm -rf "$install_dir"
    mv "$staging_dir/$archive_base" "$install_dir"
    rm -rf "$staging_dir"

    ln -sf "$install_dir/bin/gh" "$HOME/.local/bin/gh"
    cleanup_matching_dirs "$extract_path" "gh_*_linux_$arch" "$install_dir"
    write_installed_version "gh" "$gh_tag"
}

configure_gh_git_credentials() {
    if [ "$DRY_RUN" -eq 1 ]; then
        echo "Would configure git (~/.gitconfig.local) to use gh as the credential helper for github.com and gist.github.com"
        return
    fi

    if ! gh_bin=$(command -v gh); then
        echo "gh not found in PATH; skipping git credential helper setup" >&2
        return 1
    fi

    local_gitconfig="$HOME/.gitconfig.local"
    touch "$local_gitconfig"

    # Same as `gh auth setup-git`, but works before `gh auth login` has run and keeps tracked .gitconfig clean.
    for host in github.com gist.github.com; do
        git config --file "$local_gitconfig" --unset-all "credential.https://$host.helper" || true
        git config --file "$local_gitconfig" --add "credential.https://$host.helper" ""
        git config --file "$local_gitconfig" --add "credential.https://$host.helper" "!$gh_bin auth git-credential"
    done

    if ! gh auth status >/dev/null 2>&1; then
        echo "gh is not authenticated yet. Run: gh auth login"
    fi
}

# nvm.sh is not compatible with `set -u`, so relax it while nvm runs.
with_nvm() {
    set +u
    export NVM_DIR="$HOME/.nvm"
    # shellcheck source=/dev/null
    . "$NVM_DIR/nvm.sh"
    "$@"
    set -u
}

install_or_update_nvm() {
    if [ "$DRY_RUN" -eq 1 ]; then
        echo "Would fetch latest nvm release from nvm-sh/nvm"
        echo "Would install/update nvm into $HOME/.nvm"
        echo "Would install the latest Node.js LTS (with local npm) via nvm and make it the default"
        return
    fi

    nvm_version=$(github_latest_tag "nvm-sh/nvm")
    current_version=$(installed_version "nvm")

    if [ "$current_version" = "$nvm_version" ] && [ -s "$HOME/.nvm/nvm.sh" ]; then
        echo "nvm already up to date: $nvm_version"
    else
        # The shell configs already load nvm, so keep the installer away from them.
        mkdir -p "$HOME/.nvm"
        curl -fsSL "https://raw.githubusercontent.com/nvm-sh/nvm/$nvm_version/install.sh" \
            | NVM_DIR="$HOME/.nvm" PROFILE=/dev/null bash
        write_installed_version "nvm" "$nvm_version"
    fi

    with_nvm nvm install --lts
    with_nvm nvm alias default 'lts/*'
}

install_or_update_claude_code() {
    if [ "$DRY_RUN" -eq 1 ]; then
        echo "Would install/update Claude Code locally via nvm npm: @anthropic-ai/claude-code"
        return
    fi

    with_nvm npm install -g @anthropic-ai/claude-code@latest
}

install_or_update_codex() {
    if [ "$DRY_RUN" -eq 1 ]; then
        echo "Would install/update Codex CLI locally via nvm npm: @openai/codex"
        return
    fi

    with_nvm npm install -g @openai/codex@latest
}

# Antigravity CLI (agy) is distributed as a self-updating native binary rather than an npm package.
install_or_update_agy() {
    if [ "$DRY_RUN" -eq 1 ]; then
        if [ -x "$HOME/.local/bin/agy" ]; then
            echo "agy already installed at $HOME/.local/bin/agy (auto-updates in background)"
        else
            echo "Would install Antigravity CLI (agy) into $HOME/.local/bin/agy"
        fi
        return
    fi

    if [ -x "$HOME/.local/bin/agy" ]; then
        echo "agy already installed at $HOME/.local/bin/agy (auto-updates in background)"
        return
    fi

    ensure_local_dirs
    curl -fsSL https://antigravity.google/cli/install.sh | bash
}

install_or_update_paseo() {
    if is_macos; then
        paseo_app="/Applications/Paseo.app"
        paseo_cli="$paseo_app/Contents/Resources/bin/paseo"

        if [ "$DRY_RUN" -eq 1 ]; then
            if [ -d "$paseo_app" ]; then
                echo "Would keep/update Paseo Desktop at $paseo_app and link $HOME/.local/bin/paseo"
            else
                echo "Would install Paseo Desktop cask via Homebrew and link $HOME/.local/bin/paseo"
            fi
            return
        fi

        ensure_homebrew
        if brew_cask_installed "paseo"; then
            install_or_update_homebrew_cask "paseo"
        elif [ -d "$paseo_app" ]; then
            echo "Paseo Desktop already installed at $paseo_app (managed by app auto-updates)"
        else
            install_or_update_homebrew_cask "paseo"
        fi

        if [ -x "$paseo_cli" ]; then
            ensure_local_dirs
            ln -sf "$paseo_cli" "$HOME/.local/bin/paseo"
        fi
    else
        if [ "$DRY_RUN" -eq 1 ]; then
            echo "Would install/update Paseo CLI locally via nvm npm: @getpaseo/cli"
            return
        fi

        with_nvm npm install -g @getpaseo/cli@latest
    fi
}

cleanup_binary_tools() {
    arch=$(get_helix_arch)
    os=$(get_os)

    if [ "$arch" != "unsupported" ] && [ "$os" != "unsupported" ]; then
        helix_version=$(installed_version "helix")
        keep_dir=""

        if [ -n "$helix_version" ]; then
            keep_dir="$HOME/.local/share/helix-$helix_version-$arch-$os"
        fi

        cleanup_matching_dirs "$HOME/.local/share" "helix-*-$arch-$os" "$keep_dir"
    fi

    arch=$(get_hunkdiff_arch)
    os=$(get_hunkdiff_os)

    if [ "$arch" != "unsupported" ] && [ "$os" != "unsupported" ]; then
        hunkdiff_version=$(installed_version "hunkdiff")
        keep_dir=""

        if [ -n "$hunkdiff_version" ]; then
            keep_dir="$HOME/.local/share/hunkdiff-$hunkdiff_version-$os-$arch"
        fi

        cleanup_matching_dirs "$HOME/.local/share" "hunkdiff-*-$os-$arch" "$keep_dir"
        run rm -rf "$HOME/.local/share/hunkdiff-$os-$arch"
    fi

    arch=$(get_lazygit_arch)
    os=$(get_lazygit_os)

    if [ "$arch" != "unsupported" ] && [ "$os" != "unsupported" ]; then
        lazygit_version=$(installed_version "lazygit")
        keep_dir=""

        if [ -n "$lazygit_version" ]; then
            keep_dir="$HOME/.local/share/lazygit-$lazygit_version-$os-$arch"
        fi

        cleanup_matching_dirs "$HOME/.local/share" "lazygit-*-$os-$arch" "$keep_dir"
    fi

    arch=$(get_amd64_or_arm64_arch)
    os=$(get_darwin_or_linux_os)

    if [ "$arch" != "unsupported" ] && [ "$os" != "unsupported" ]; then
        fzf_version=$(installed_version "fzf")
        keep_dir=""

        if [ -n "$fzf_version" ]; then
            keep_dir="$HOME/.local/share/fzf-$fzf_version-$os-$arch"
        fi

        cleanup_matching_dirs "$HOME/.local/share" "fzf-*-$os-$arch" "$keep_dir"

        direnv_version=$(installed_version "direnv")
        keep_dir=""

        if [ -n "$direnv_version" ]; then
            keep_dir="$HOME/.local/share/direnv-$direnv_version-$os-$arch"
        fi

        cleanup_matching_dirs "$HOME/.local/share" "direnv-*-$os-$arch" "$keep_dir"
    fi

    arch=$(get_amd64_or_arm64_arch)
    os=$(get_os)

    if [ "$arch" != "unsupported" ] && [ "$os" != "unsupported" ]; then
        jq_version=$(installed_version "jq")
        keep_dir=""

        if [ -n "$jq_version" ]; then
            keep_dir="$HOME/.local/share/jq-$jq_version-$os-$arch"
        fi

        cleanup_matching_dirs "$HOME/.local/share" "jq-*-$os-$arch" "$keep_dir"
    fi

    if ! is_macos; then
        arch=$(get_gh_arch)
        os=$(get_os)

        if [ "$arch" != "unsupported" ] && [ "$os" = "linux" ]; then
            gh_tag=$(installed_version "gh")
            keep_dir=""

            if [ -n "$gh_tag" ]; then
                keep_dir="$HOME/.local/share/gh_${gh_tag#v}_linux_$arch"
            fi

            cleanup_matching_dirs "$HOME/.local/share" "gh_*_linux_$arch" "$keep_dir"
        fi
    fi
}

resolve_tuckr() {
    if command -v tuckr >/dev/null 2>&1; then
        command -v tuckr
    elif [ -x "$HOME/.cargo/bin/tuckr" ]; then
        echo "$HOME/.cargo/bin/tuckr"
    else
        echo "tuckr is not installed. Run './environment.sh install' first." >&2
        return 1
    fi
}

sync_dotfiles() {
    groups=(git helix shell starship)

    if is_macos; then
        groups+=(ghostty)
    fi

    if [ "$DRY_RUN" -eq 1 ]; then
        echo "Would sync dotfiles with Tuckr: ${groups[*]}"
        return
    fi

    # Preserve an existing unmanaged ~/.gitconfig into ~/.gitconfig.local before Tuckr links git.
    if [ -f "$HOME/.gitconfig" ] && [ ! -L "$HOME/.gitconfig" ] && [ ! -e "$HOME/.gitconfig.local" ]; then
        echo "Preserving existing $HOME/.gitconfig to $HOME/.gitconfig.local"
        cp "$HOME/.gitconfig" "$HOME/.gitconfig.local"
    fi

    tuckr_bin="$(resolve_tuckr)"

    echo "Syncing dotfiles with Tuckr: ${groups[*]}"
    ensure_dotfile_target_dirs
    "$tuckr_bin" add -fy "${groups[@]}"
}

add_to_path() {
    echo "Configuring shell integration for $SHELL"

    path_line='export PATH="$HOME/.local/bin:$PATH"'
    cargo_line='[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"'

    case "$SHELL" in
        */bash)
            if is_managed_by_dotfiles "$HOME/.bashrc"; then
                echo "$HOME/.bashrc is managed by dotfiles; skipping append"
                return
            fi
            append_line_once "$HOME/.bashrc" "$path_line"
            append_line_once "$HOME/.bashrc" "$cargo_line"
            append_line_once "$HOME/.bashrc" 'command -v starship >/dev/null 2>&1 && eval "$(starship init bash)"'
            append_line_once "$HOME/.bashrc" 'command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init bash)"'
            append_line_once "$HOME/.bashrc" 'command -v worktree-bin >/dev/null 2>&1 && eval "$(worktree-bin init bash)"'
            if [ "$WITH_AI" -eq 1 ]; then
                append_line_once "$HOME/.bashrc" 'export NVM_DIR="$HOME/.nvm"'
                append_line_once "$HOME/.bashrc" '[ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"'
            fi
            ;;
        */zsh)
            if is_managed_by_dotfiles "$HOME/.zshrc"; then
                echo "$HOME/.zshrc is managed by dotfiles; skipping append"
                return
            fi
            append_line_once "$HOME/.zshrc" "$path_line"
            append_line_once "$HOME/.zshrc" "$cargo_line"
            append_line_once "$HOME/.zshrc" 'command -v starship >/dev/null 2>&1 && eval "$(starship init zsh)"'
            append_line_once "$HOME/.zshrc" 'command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init zsh)"'
            append_line_once "$HOME/.zshrc" 'command -v worktree-bin >/dev/null 2>&1 && eval "$(worktree-bin init zsh)"'
            if [ "$WITH_AI" -eq 1 ]; then
                append_line_once "$HOME/.zshrc" 'export NVM_DIR="$HOME/.nvm"'
                append_line_once "$HOME/.zshrc" '[ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"'
            fi
            ;;
        */fish)
            append_line_once "$HOME/.config/fish/config.fish" "fish_add_path $HOME/.local/bin"
            append_line_once "$HOME/.config/fish/config.fish" "fish_add_path $HOME/.cargo/bin"
            append_line_once "$HOME/.config/fish/config.fish" "starship init fish | source"
            append_line_once "$HOME/.config/fish/config.fish" "zoxide init fish | source"
            ;;
        *)
            echo "Unsupported shell: $SHELL"
            echo "Please manually add: $HOME/.local/bin and $HOME/.cargo/bin to your PATH"
            ;;
    esac
}

install_or_update_base_environment() {
    install_or_update_uv
    install_or_update_uv_tools
    install_or_update_rust_toolchain
    install_or_update_rust_programs
    install_or_update_starship
}

install_or_update_binary_tools() {
    install_or_update_helix
    install_or_update_hunkdiff
    install_or_update_lazygit
    install_or_update_fzf
    install_or_update_jq
    install_or_update_direnv
}

install_or_update_dev_tools() {
    install_gh
    configure_gh_git_credentials
}

link_agent_path() {
    src="$1"
    dst="$2"

    if [ "$DRY_RUN" -eq 1 ]; then
        echo "Would link $dst -> $src"
        return
    fi

    mkdir -p "$(dirname "$dst")"

    if [ -e "$dst" ] && [ ! -L "$dst" ]; then
        backup="$dst.bak"
        if [ -e "$backup" ]; then
            backup="$dst.bak.$(date +%Y%m%d%H%M%S)"
        fi
        echo "Backing up existing $dst to $backup"
        mv "$dst" "$backup"
    fi

    ln -sfn "$src" "$dst"
}

cleanup_stale_agent_skill_links() {
    target_dir="$1"
    skills_prefix="$DOTFILES_DIR/Agents/skills/"

    [ -d "$target_dir" ] || return 0

    for entry in "$target_dir"/*; do
        [ -L "$entry" ] || continue
        link_dest=$(readlink "$entry") || continue
        case "$link_dest" in
            "$skills_prefix"*)
                if [ ! -e "$entry" ]; then
                    run rm -f "$entry"
                fi
                ;;
        esac
    done
}

sync_agent_customizations() {
    agents_dir="$DOTFILES_DIR/Agents"
    rules_src="$agents_dir/RULES.md"
    skills_src_dir="$agents_dir/skills"

    echo "Syncing curated agent rules and skills"

    if [ -f "$rules_src" ]; then
        link_agent_path "$rules_src" "$HOME/.claude/CLAUDE.md"
        link_agent_path "$rules_src" "$HOME/.codex/AGENTS.md"
        link_agent_path "$rules_src" "$HOME/.gemini/config/AGENTS.md"
    fi

    skill_targets=(
        "$HOME/.agents/skills"
        "$HOME/.claude/skills"
        "$HOME/.gemini/config/skills"
    )

    if [ -d "$skills_src_dir" ]; then
        for skill_dir in "$skills_src_dir"/*; do
            [ -d "$skill_dir" ] || continue
            [ -f "$skill_dir/SKILL.md" ] || continue
            skill_name="$(basename "$skill_dir")"

            for target_dir in "${skill_targets[@]}"; do
                link_agent_path "$skill_dir" "$target_dir/$skill_name"
            done
        done
    fi

    for target_dir in "${skill_targets[@]}"; do
        cleanup_stale_agent_skill_links "$target_dir"
    done
}

install_or_update_ai_tools() {
    install_or_update_nvm
    install_or_update_claude_code
    install_or_update_codex
    install_or_update_agy
    install_or_update_paseo
    sync_agent_customizations
}

install_or_update_macos_apps() {
    if ! is_macos; then
        echo "Skipping macOS apps: not running on macOS"
        return
    fi

    install_or_update_ghostty
}

doctor_check_cmd() {
    name="$1"
    if resolved=$(command -v "$name" 2>/dev/null); then
        printf '[ok]   %-20s %s\n' "$name" "$resolved"
        DOCTOR_OK=$((DOCTOR_OK + 1))
    else
        printf '[miss] %-20s not found in PATH\n' "$name"
        DOCTOR_MISSING=$((DOCTOR_MISSING + 1))
    fi
}

doctor_check_link() {
    path="$1"
    expected_prefix="$2"

    if [ ! -e "$path" ]; then
        if [ -L "$path" ]; then
            printf '[miss] %-44s broken symlink -> %s\n' "$path" "$(readlink "$path" 2>/dev/null || echo '?')"
        else
            printf '[miss] %-44s missing\n' "$path"
        fi
        DOCTOR_MISSING=$((DOCTOR_MISSING + 1))
        return
    fi

    if [ -L "$path" ]; then
        dest=$(readlink "$path")
        case "$dest" in
            "$expected_prefix"*)
                printf '[ok]   %-44s -> %s\n' "$path" "$dest"
                DOCTOR_OK=$((DOCTOR_OK + 1))
                return
                ;;
        esac
    fi

    # Accept files inside a symlinked parent directory (e.g. ~/.config/helix -> dotfiles/.../helix).
    parent_dir=$(dirname "$path")
    if [ -L "$parent_dir" ]; then
        parent_dest=$(readlink "$parent_dir")
        case "$parent_dest" in
            "$expected_prefix"*)
                printf '[ok]   %-44s (via %s)\n' "$path" "$parent_dir"
                DOCTOR_OK=$((DOCTOR_OK + 1))
                return
                ;;
        esac
    fi

    printf '[warn] %-44s exists, not linked to dotfiles\n' "$path"
    DOCTOR_MISSING=$((DOCTOR_MISSING + 1))
}

run_doctor() {
    DOCTOR_OK=0
    DOCTOR_MISSING=0

    if [ -s "$HOME/.nvm/nvm.sh" ]; then
        set +u
        export NVM_DIR="$HOME/.nvm"
        # shellcheck source=/dev/null
        . "$NVM_DIR/nvm.sh" >/dev/null 2>&1 || true
        set -u
    fi

    echo "=== Core CLI tools ==="
    for cmd in uv ruff ty cargo cargo-binstall tuckr starship hx hunk lazygit fzf jq direnv rg fd bat delta dust zoxide worktree-bin gh; do
        doctor_check_cmd "$cmd"
    done

    if is_macos; then
        echo ""
        echo "=== macOS apps ==="
        if [ -d "/Applications/Ghostty.app" ] || command -v ghostty >/dev/null 2>&1; then
            printf '[ok]   %-20s installed\n' "ghostty"
            DOCTOR_OK=$((DOCTOR_OK + 1))
        else
            printf '[miss] %-20s not found\n' "ghostty"
            DOCTOR_MISSING=$((DOCTOR_MISSING + 1))
        fi
    fi

    if [ "$WITH_AI" -eq 1 ]; then
        echo ""
        echo "=== AI tools ==="
        if [ -s "$HOME/.nvm/nvm.sh" ]; then
            printf '[ok]   %-20s %s\n' "nvm" "$HOME/.nvm/nvm.sh"
            DOCTOR_OK=$((DOCTOR_OK + 1))
        else
            printf '[miss] %-20s %s not found\n' "nvm" "$HOME/.nvm/nvm.sh"
            DOCTOR_MISSING=$((DOCTOR_MISSING + 1))
        fi

        for cmd in claude codex agy paseo; do
            doctor_check_cmd "$cmd"
        done
    fi

    echo ""
    echo "=== Dotfile symlinks ==="
    for dotfile in \
        "$HOME/.gitconfig" \
        "$HOME/.config/git/ignore" \
        "$HOME/.config/helix/config.toml" \
        "$HOME/.config/helix/languages.toml" \
        "$HOME/.config/starship.toml" \
        "$HOME/.bashrc" \
        "$HOME/.zshrc" \
        "$HOME/.config/shell/functions.sh"
    do
        doctor_check_link "$dotfile" "$DOTFILES_DIR/Configs/"
    done

    if is_macos; then
        doctor_check_link "$HOME/.config/ghostty/config" "$DOTFILES_DIR/Configs/"
    fi

    if [ "$WITH_AI" -eq 1 ]; then
        echo ""
        echo "=== Agent rules & skills ==="
        for rules_link in \
            "$HOME/.claude/CLAUDE.md" \
            "$HOME/.codex/AGENTS.md" \
            "$HOME/.gemini/config/AGENTS.md"
        do
            doctor_check_link "$rules_link" "$DOTFILES_DIR/Agents/"
        done

        for skill_dir in "$DOTFILES_DIR/Agents/skills"/*; do
            [ -d "$skill_dir" ] || continue
            [ -f "$skill_dir/SKILL.md" ] || continue
            skill_name="$(basename "$skill_dir")"
            for target_dir in "$HOME/.agents/skills" "$HOME/.claude/skills" "$HOME/.gemini/config/skills"; do
                doctor_check_link "$target_dir/$skill_name" "$DOTFILES_DIR/Agents/skills/"
            done
        done
    fi

    echo ""
    echo "Doctor summary: $DOCTOR_OK ok, $DOCTOR_MISSING missing/unlinked"
    [ "$DOCTOR_MISSING" -eq 0 ]
}

main() {
    parse_args "$@"

    case "$MODE" in
        install|update)
            install_or_update_base_environment
            install_or_update_binary_tools
            install_or_update_dev_tools
            if [ "$WITH_AI" -eq 1 ]; then
                install_or_update_ai_tools
            else
                echo "Skipping AI tools group (--without-ai)"
            fi
            install_or_update_macos_apps
            apply_theme "$(current_theme)"
            sync_dotfiles
            add_to_path
            ;;
        install-ai|update-ai)
            install_or_update_ai_tools
            ;;
        sync-ai)
            sync_agent_customizations
            ;;
        doctor)
            run_doctor
            ;;
        update-helix)
            install_or_update_helix
            ;;
        update-hunkdiff)
            install_or_update_hunkdiff
            ;;
        update-lazygit)
            install_or_update_lazygit
            ;;
        update-fzf)
            install_or_update_fzf
            ;;
        update-jq)
            install_or_update_jq
            ;;
        update-direnv)
            install_or_update_direnv
            ;;
        update-ghostty)
            install_or_update_ghostty
            ;;
        theme)
            apply_theme "$(current_theme)"
            sync_dotfiles
            ;;
        theme-list)
            list_themes
            ;;
        cleanup)
            cleanup_binary_tools
            ;;
    esac
}

main "$@"
