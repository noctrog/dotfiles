#!/bin/bash

set -euo pipefail

export PATH="$HOME/.local/bin:$HOME/.cargo/bin:$PATH"

DRY_RUN=0
MODE="install"
THEME_NAME=""
DOTFILES_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
THEME_FILE="$DOTFILES_DIR/.theme"
DEFAULT_THEME="catppuccin-mocha"
VERSION_DIR="$HOME/.local/share/.dotfiles-tool-versions"
CARGO_PACKAGES=(du-dust zoxide cargo-cache viu tuckr worktree)
CARGO_UPDATE_RUSTFLAGS="--cfg=rustix_use_libc"

usage() {
    cat <<EOF
Usage: $0 [install|update|update-helix|update-hunkdiff|update-lazygit|update-ghostty|update-cmux|theme|theme-list|cleanup] [theme-name] [--dry-run]

Commands:
  install          Install the full development environment. This is the default.
  update           Update the full development environment.
  update-helix     Update only Helix.
  update-hunkdiff  Update only hunkdiff.
  update-lazygit   Update only lazygit.
  update-ghostty   Update only Ghostty on macOS.
  update-cmux      Update only cmux on macOS.
  theme NAME       Set the shared UI theme and sync dotfiles.
  theme-list       List supported shared UI themes.
  cleanup          Remove old extracted binary tool versions.

Options:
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
            -h|--help|help)
                usage
                exit 0
                ;;
            install|update|update-helix|update-hunkdiff|update-lazygit|update-ghostty|update-cmux|theme-list|cleanup)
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

run_with_rustflags() {
    extra_rustflags="$1"
    shift

    if [ -n "${RUSTFLAGS:-}" ]; then
        RUSTFLAGS="$RUSTFLAGS $extra_rustflags" run "$@"
    else
        RUSTFLAGS="$extra_rustflags" run "$@"
    fi
}

ensure_local_dirs() {
    run mkdir -p "$HOME/.local/bin" "$HOME/.local/share" "$VERSION_DIR"
}

ensure_dotfile_target_dirs() {
    run mkdir -p "$HOME/.config" "$HOME/.local/bin"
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

cleanup_matching_dirs() {
    base_dir="$1"
    pattern="$2"
    keep_dir="${3:-}"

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

get_gh_arch() {
    case "$(uname -m)" in
        x86_64) echo "amd64" ;;
        arm64|aarch64) echo "arm64" ;;
        *) echo "unsupported" ;;
    esac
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

install_or_update_cmux() {
    if ! is_macos; then
        echo "Skipping cmux: macOS only"
        return
    fi

    if [ "$DRY_RUN" -eq 1 ]; then
        echo "Would tap Homebrew repository: manaflow-ai/cmux"
        echo "Would install/update Homebrew cask: cmux"
        echo "Would link cmux CLI into $HOME/.local/bin/cmux"
        return
    fi

    ensure_homebrew
    brew tap manaflow-ai/cmux
    install_or_update_homebrew_cask "cmux"

    cmux_cli="/Applications/cmux.app/Contents/Resources/bin/cmux"

    if [ -x "$cmux_cli" ]; then
        ensure_local_dirs
        ln -sf "$cmux_cli" "$HOME/.local/bin/cmux"
    fi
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

    . "$HOME/.cargo/env"
}

install_or_update_rust_programs() {
    if [ "$DRY_RUN" -eq 1 ]; then
        echo "Would install/update cargo packages: ${CARGO_PACKAGES[*]}"
        echo "Would install/update cargo-update with RUSTFLAGS=$CARGO_UPDATE_RUSTFLAGS"
        echo "Would clean cargo cache"
        return
    fi

    . "$HOME/.cargo/env"

    cargo install --locked "${CARGO_PACKAGES[@]}"

    if ! command -v cargo-install-update >/dev/null 2>&1; then
        run_with_rustflags "$CARGO_UPDATE_RUSTFLAGS" cargo install --locked cargo-update
    fi

    if command -v cargo-install-update >/dev/null 2>&1; then
        cargo install-update "${CARGO_PACKAGES[@]}"
        run_with_rustflags "$CARGO_UPDATE_RUSTFLAGS" cargo install-update cargo-update
    fi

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
        echo "Would configure git to use gh as the credential helper for github.com and gist.github.com"
        return
    fi

    if ! gh_bin=$(command -v gh); then
        echo "gh not found in PATH; skipping git credential helper setup" >&2
        return 1
    fi

    # Same as `gh auth setup-git`, but works before `gh auth login` has run.
    for host in github.com gist.github.com; do
        git config --global --unset-all "credential.https://$host.helper" || true
        git config --global --add "credential.https://$host.helper" ""
        git config --global --add "credential.https://$host.helper" "!$gh_bin auth git-credential"
    done

    if ! gh auth status >/dev/null 2>&1; then
        echo "gh is not authenticated yet. Run: gh auth login"
    fi
}

install_or_update_herdr() {
    if [ "$DRY_RUN" -eq 1 ]; then
        if command -v herdr >/dev/null 2>&1; then
            echo "Would update herdr"
        else
            echo "Would install herdr into $HOME/.local/bin"
        fi
        return
    fi

    if command -v herdr >/dev/null 2>&1; then
        herdr update
    else
        curl -fsSL https://herdr.dev/install.sh | sh
    fi
}

install_or_update_claude_code() {
    if [ "$DRY_RUN" -eq 1 ]; then
        if command -v claude >/dev/null 2>&1; then
            echo "Would update Claude Code"
        else
            echo "Would install Claude Code into $HOME/.local/bin"
        fi
        return
    fi

    if command -v claude >/dev/null 2>&1; then
        claude update
    else
        curl -fsSL https://claude.ai/install.sh | bash
    fi
}

# nvm.sh is not compatible with `set -u`, so relax it while nvm runs.
with_nvm() {
    set +u
    export NVM_DIR="$HOME/.nvm"
    . "$NVM_DIR/nvm.sh"
    "$@"
    set -u
}

install_or_update_nvm() {
    if [ "$DRY_RUN" -eq 1 ]; then
        echo "Would fetch latest nvm release from nvm-sh/nvm"
        echo "Would install/update nvm into $HOME/.nvm"
        echo "Would install the latest Node.js LTS with nvm and make it the default"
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

install_or_update_codex() {
    if [ "$DRY_RUN" -eq 1 ]; then
        echo "Would install/update Codex CLI with npm: @openai/codex"
        return
    fi

    with_nvm npm install -g @openai/codex@latest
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
    groups=(helix shell starship)

    if is_macos; then
        groups+=(ghostty)
    fi

    if [ "$DRY_RUN" -eq 1 ]; then
        echo "Would sync dotfiles with Tuckr: ${groups[*]}"
        return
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
            append_line_once "$HOME/.bashrc" 'export NVM_DIR="$HOME/.nvm"'
            append_line_once "$HOME/.bashrc" '[ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"'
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
            append_line_once "$HOME/.zshrc" 'export NVM_DIR="$HOME/.nvm"'
            append_line_once "$HOME/.zshrc" '[ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"'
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
    install_or_update_rust_toolchain
    install_or_update_rust_programs
    install_or_update_starship
}

install_or_update_binary_tools() {
    install_or_update_helix
    install_or_update_hunkdiff
    install_or_update_lazygit
}

install_or_update_dev_tools() {
    install_gh
    configure_gh_git_credentials
    install_or_update_herdr
    install_or_update_claude_code
    install_or_update_nvm
    install_or_update_codex
}

install_or_update_macos_apps() {
    if ! is_macos; then
        echo "Skipping macOS apps: not running on macOS"
        return
    fi

    install_or_update_ghostty
    install_or_update_cmux
}

main() {
    parse_args "$@"

    case "$MODE" in
        install|update)
            install_or_update_base_environment
            install_or_update_binary_tools
            install_or_update_dev_tools
            install_or_update_macos_apps
            apply_theme "$(current_theme)"
            sync_dotfiles
            add_to_path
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
        update-ghostty)
            install_or_update_ghostty
            ;;
        update-cmux)
            install_or_update_cmux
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
