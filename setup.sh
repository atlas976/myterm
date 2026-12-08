#!/bin/bash

set -euo pipefail

DRY_RUN=false
NO_SHELL_CHANGE=false

for arg in "$@"; do
    case "$arg" in
        --dry-run) DRY_RUN=true ;;
        --no-shell-change) NO_SHELL_CHANGE=true ;;
        -h|--help)
            echo "Usage: ./setup.sh [--dry-run] [--no-shell-change]"
            exit 0
            ;;
        *)
            echo "ERROR: Unknown option: $arg" >&2
            exit 2
            ;;
    esac
done

if [ "$(uname -s)" != Darwin ]; then
    echo "ERROR: myterm setup requires macOS." >&2
    exit 1
fi

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

fatal() {
    local message=$1
    local code=${2:-1}

    printf 'ERROR: %s\n' "$message" >&2
    exit "$code"
}

run_step() {
    local label=$1
    shift

    if [ "$DRY_RUN" = true ]; then
        printf '  -> Would run:'
        printf ' %q' "$@"
        printf '\n'
        return
    fi

    local status=0
    "$@" || status=$?
    if [ "$status" -ne 0 ]; then
        fatal "$label failed (exit $status)." "$status"
    fi
}

ensure_homebrew() {
    if command -v brew > /dev/null; then
        return
    fi

    if [ -x /opt/homebrew/bin/brew ]; then
        export PATH="/opt/homebrew/bin:$PATH"
    elif [ -x /usr/local/bin/brew ]; then
        export PATH="/usr/local/bin:$PATH"
    else
        run_step "Install Homebrew" /bin/bash -o pipefail -c \
            'curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh | /bin/bash'
        export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
    fi
}

install_packages() {
    local entry
    local formulae=()
    local casks=()

    ensure_homebrew
    for entry in git:git zsh:zsh neovim:nvim ripgrep:rg fd:fd tree-sitter-cli:tree-sitter zoxide:zoxide; do
        if ! command -v "${entry#*:}" > /dev/null; then
            formulae+=("${entry%%:*}")
        fi
    done
    if ! brew list --formula --versions node > /dev/null 2>&1; then
        formulae+=(node)
    fi
    if ! brew list --formula --versions zsh-autosuggestions > /dev/null 2>&1; then
        formulae+=(zsh-autosuggestions)
    fi

    for entry in rex-app:rex nikitabobko/tap/aerospace:aerospace karabiner-elements:karabiner_cli codex:codex; do
        if ! command -v "${entry#*:}" > /dev/null; then
            casks+=("${entry%%:*}")
        fi
    done
    for entry in vorssaint font-meslo-lg-nerd-font; do
        if ! brew list --cask --versions "$entry" > /dev/null 2>&1; then
            casks+=("$entry")
        fi
    done
    if [ ! -d /Applications/Vivaldi.app ] && [ ! -d "$HOME/Applications/Vivaldi.app" ] \
        && ! brew list --cask --versions vivaldi > /dev/null 2>&1; then
        casks+=(vivaldi)
    fi

    if [ "${#formulae[@]}" -gt 0 ]; then
        run_step "Install Homebrew packages" brew install "${formulae[@]}"
    fi
    if [ "${#casks[@]}" -gt 0 ]; then
        run_step "Install Homebrew casks" brew install --cask "${casks[@]}"
    fi
}

# Default shell setup and shell plugin bootstrap.
POWERLEVEL10K_COMMIT=604f19a9eaa18e76db2e60b8d446d5f879065f90

ensure_login_shell_allowed() {
    local zsh_path=$1

    if grep -Fqx "$zsh_path" /etc/shells; then
        return 0
    fi

    echo "Registering $zsh_path as an allowed login shell..."
    # shellcheck disable=SC2016 # $1 is expanded by the privileged child shell.
    run_step "Register Zsh in /etc/shells" sudo sh -c 'printf "%s\n" "$1" >> /etc/shells' sh "$zsh_path"
}

set_login_shell() {
    if [ "$NO_SHELL_CHANGE" = true ]; then
        echo "Skipping default shell change."
        return 0
    fi

    local current_shell
    local zsh_path
    if ! current_shell=$(dscl . -read "/Users/$(id -un)" UserShell | awk '{print $2}'); then
        fatal "Could not read the current login shell."
    fi
    zsh_path="$(command -v zsh || true)"
    if [ -z "$zsh_path" ] && [ "$DRY_RUN" = true ]; then
        echo "  -> Would set Zsh as the login shell after installation."
        return
    fi
    if [ -z "$zsh_path" ]; then
        fatal "zsh is not available on PATH after package installation; fix the installation, then rerun ./setup.sh."
    fi

    if [ "$current_shell" != "$zsh_path" ]; then
        ensure_login_shell_allowed "$zsh_path"
        echo "Changing default shell to Zsh..."
        run_step "Change default shell to Zsh" chsh -s "$zsh_path"
    fi
}

ensure_powerlevel10k() {
    local checkout_root
    local checkout_dir
    local repository=https://github.com/romkatv/powerlevel10k.git

    echo "Setting up Zsh plugins..."
    if [ -d "$HOME/.powerlevel10k" ]; then
        echo "  -> Powerlevel10k is already installed."
        return 0
    fi

    if [ -e "$HOME/.powerlevel10k" ]; then
        fatal "$HOME/.powerlevel10k exists but is not a directory."
    fi

    if [ "$DRY_RUN" = true ]; then
        run_step "Clone Powerlevel10k" git clone --no-checkout "$repository" "$HOME/.powerlevel10k"
        run_step "Check out pinned Powerlevel10k" git -C "$HOME/.powerlevel10k" checkout --detach "$POWERLEVEL10K_COMMIT"
        return 0
    fi

    checkout_root="$(mktemp -d "$HOME/.powerlevel10k.XXXXXX")"
    checkout_dir="$checkout_root/repository"
    run_step "Clone Powerlevel10k" git clone --no-checkout "$repository" "$checkout_dir"
    run_step "Check out pinned Powerlevel10k" git -C "$checkout_dir" checkout --detach "$POWERLEVEL10K_COMMIT"
    run_step "Install pinned Powerlevel10k" mv "$checkout_dir" "$HOME/.powerlevel10k"
    run_step "Remove Powerlevel10k temporary directory" rmdir "$checkout_root"
}

validate_setup_sources() {
    local path
    for path in zsh/.zshrc zsh/.p10k.zsh zsh/.secrets.example nvim/init.lua nvim/lua \
        rex/init.lua 'rex/themes/Gruvbox Dark' aerospace/aerospace.toml karabiner/karabiner.json \
        codex/config.toml codex/AGENTS.md codex/scripts/safe_commit.sh; do
        [ -e "$REPO_DIR/$path" ] || fatal "Required setup source is missing: $path"
    done
}

install_config() {
    local action=$1
    local source=$2
    local target=$3
    local backup

    if [ "$action" = link ] && [ -L "$target" ] && [ "$(readlink "$target")" = "$source" ]; then
        return
    fi
    if [ "$action" = copy ] && [ ! -L "$target" ] && [ -f "$target" ] && cmp -s "$source" "$target"; then
        return
    fi

    if [ -e "$target" ] || [ -L "$target" ]; then
        if [ ! -L "$target" ] && [ ! -f "$target" ]; then
            if [ ! -d "$target" ] || [ ! -d "$source" ]; then
                fatal "Unexpected file type at $target."
            fi
        fi
        backup="$target.backup"
        while [ -e "$backup" ] || [ -L "$backup" ]; do
            backup="$backup.1"
        done
        run_step "Back up $target" mv "$target" "$backup"
        echo "  -> Backed up $target to $backup"
    fi

    if [ "$action" = link ]; then
        run_step "Link $target" ln -s "$source" "$target"
    else
        run_step "Copy $target" cp "$source" "$target"
    fi
}

install_configs() {
    local config="$HOME/.config"
    local xdg_config="${XDG_CONFIG_HOME:-$config}"
    local nvim_config="$xdg_config/nvim"
    local rex_config="$xdg_config/rex"
    local skill

    echo "Installing dotfiles..."
    run_step "Create configuration directories" mkdir -p \
        "$HOME/.local/bin" "$nvim_config" "$rex_config/themes" "$config/aerospace" \
        "$config/karabiner/assets/complex_modifications" "$HOME/.codex/scripts" "$HOME/.agents/skills"

    install_config link "$REPO_DIR/zsh/.zshrc" "$HOME/.zshrc"
    install_config link "$REPO_DIR/zsh/.p10k.zsh" "$HOME/.p10k.zsh"
    install_config link "$REPO_DIR/nvim/init.lua" "$nvim_config/init.lua"
    install_config link "$REPO_DIR/nvim/lua" "$nvim_config/lua"
    install_config link "$REPO_DIR/rex/init.lua" "$rex_config/init.lua"
    install_config link "$REPO_DIR/rex/themes/Gruvbox Dark" "$rex_config/themes/Gruvbox Dark"
    install_config link "$REPO_DIR/aerospace/aerospace.toml" "$config/aerospace/aerospace.toml"
    install_config copy "$REPO_DIR/karabiner/karabiner.json" "$config/karabiner/karabiner.json"
    install_config copy "$REPO_DIR/codex/config.toml" "$HOME/.codex/config.toml"
    install_config link "$REPO_DIR/codex/AGENTS.md" "$HOME/.codex/AGENTS.md"
    install_config link "$REPO_DIR/codex/scripts/safe_commit.sh" "$HOME/.codex/scripts/safe_commit.sh"
    for skill in "$REPO_DIR"/.agents/skills/*; do
        [ -d "$skill" ] || continue
        install_config link "$skill" "$HOME/.agents/skills/${skill##*/}"
    done
}

setup_secrets() {
    local target="$HOME/.secrets"
    if [ ! -e "$target" ] && [ ! -L "$target" ]; then
        # shellcheck disable=SC2016 # The child shell expands its own arguments.
        run_step "Create private secrets template" /bin/bash -c \
            'umask 077; set -C; cat "$1" > "$2"' bash "$REPO_DIR/zsh/.secrets.example" "$target"
    fi
}

echo "Setting up myterm on macOS from $REPO_DIR"
validate_setup_sources
install_packages
ensure_powerlevel10k
install_configs
setup_secrets
set_login_shell
echo "Setup complete."
