#!/bin/bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_DIR="$(mktemp -d "${TMPDIR:-/tmp}/myterm-tests.XXXXXX")"
trap 'rm -rf "$TEST_DIR"' EXIT

BIN_DIR="$TEST_DIR/bin"
mkdir -p "$BIN_DIR" "$TEST_DIR/installed"
for tool in zsh nvim rg fd rex aerospace; do
    ln -s /usr/bin/true "$BIN_DIR/$tool"
done
for tool in chsh sudo; do
    ln -s /usr/bin/false "$BIN_DIR/$tool"
done
touch "$TEST_DIR/installed/node" "$TEST_DIR/installed/vorssaint"

cat > "$BIN_DIR/dscl" <<'STUB'
#!/bin/bash
printf 'UserShell: %s\n' "$(command -v zsh)"
STUB

cat > "$BIN_DIR/git" <<'STUB'
#!/bin/bash
set -eu
case "$1" in
    clone) mkdir "$4" ;;
    -C)
        [ "$3" = checkout ] && [ "$4" = --detach ]
        printf '%s\n' "$5" > "$2/test-revision"
        ;;
    *) exit 99 ;;
esac
STUB

cat > "$BIN_DIR/brew" <<'STUB'
#!/bin/bash
set -euo pipefail
case "$1" in
    list) test -f "$TEST_DIR/installed/$4" ;;
    install)
        printf '%s\n' "$*" >> "$TEST_DIR/brew.log"
        if [ "${FAIL_BREW:-0}" = 1 ]; then
            echo "Mock Homebrew failure"
            exit 23
        fi
        shift
        for package in "$@"; do
            case "$package" in
                --cask) ;;
                tree-sitter-cli) ln -s /usr/bin/true "$TEST_DIR/bin/tree-sitter" ;;
                zoxide) ln -s /usr/bin/true "$TEST_DIR/bin/zoxide" ;;
                karabiner-elements) ln -s /usr/bin/true "$TEST_DIR/bin/karabiner_cli" ;;
                codex) ln -s /usr/bin/true "$TEST_DIR/bin/codex" ;;
                *) touch "$TEST_DIR/installed/$package" ;;
            esac
        done
        ;;
    *) exit 99 ;;
esac
STUB
chmod +x "$BIN_DIR/brew" "$BIN_DIR/dscl" "$BIN_DIR/git"

run_setup() {
    local home=$1
    local config_home=$2
    shift 2
    HOME="$home" TEST_DIR="$TEST_DIR" XDG_CACHE_HOME="$home/cache" XDG_CONFIG_HOME="$config_home" \
        PATH="$BIN_DIR:/usr/bin:/bin:/usr/sbin:/sbin" /bin/bash "$ROOT_DIR/setup.sh" "$@"
}

echo "TEST: dry run leaves home and packages untouched"
run_setup "$TEST_DIR/dry" "" --dry-run > "$TEST_DIR/dry.log"
grep -Fq 'Would run: brew install tree-sitter-cli zoxide zsh-autosuggestions' "$TEST_DIR/dry.log"
expected_casks='  -> Would run: brew install --cask karabiner-elements codex font-meslo-lg-nerd-font'
if [ ! -d /Applications/Vivaldi.app ]; then
    expected_casks="$expected_casks vivaldi"
fi
grep -Fxq "$expected_casks" "$TEST_DIR/dry.log"
test ! -e "$TEST_DIR/dry"
test ! -e "$TEST_DIR/brew.log"

echo "TEST: Homebrew failure is reported and linking does not start"
status=0
FAIL_BREW=1 run_setup "$TEST_DIR/failure" "" > "$TEST_DIR/failure.log" 2>&1 || status=$?
test "$status" = 23
grep -Fxq 'Mock Homebrew failure' "$TEST_DIR/failure.log"
grep -Fxq 'ERROR: Install Homebrew packages failed (exit 23).' "$TEST_DIR/failure.log"
test ! -e "$TEST_DIR/failure/cache/myterm"
test ! -e "$TEST_DIR/failure/.zshrc"

echo "TEST: full macOS setup installs packages and backs up existing dotfiles"
home="$TEST_DIR/home"
mkdir "$home"
ln -s "$TEST_DIR/previous-prompt" "$home/.p10k.zsh"
printf '%s\n' 'existing zsh config' > "$home/.zshrc"
run_setup "$home" "$home/xdg"
test ! -e "$home/cache/myterm"
test "$(readlink "$home/.zshrc")" = "$ROOT_DIR/zsh/.zshrc"
test "$(cat "$home/.zshrc.backup")" = 'existing zsh config'
test "$(readlink "$home/.p10k.zsh")" = "$ROOT_DIR/zsh/.p10k.zsh"
test "$(readlink "$home/.p10k.zsh.backup")" = "$TEST_DIR/previous-prompt"
test "$(cat "$home/.powerlevel10k/test-revision")" = 604f19a9eaa18e76db2e60b8d446d5f879065f90
test "$(readlink "$home/xdg/nvim/init.lua")" = "$ROOT_DIR/nvim/init.lua"
test "$(readlink "$home/xdg/nvim/lua")" = "$ROOT_DIR/nvim/lua"
test ! -e "$home/.config/nvim"
test "$(readlink "$home/.config/aerospace/aerospace.toml")" = "$ROOT_DIR/aerospace/aerospace.toml"
test "$(readlink "$home/xdg/rex/init.lua")" = "$ROOT_DIR/rex/init.lua"
test "$(readlink "$home/xdg/rex/themes/Gruvbox Dark")" = "$ROOT_DIR/rex/themes/Gruvbox Dark"
test "$(readlink "$home/.agents/skills/rex")" = "$ROOT_DIR/.agents/skills/rex"
for config in karabiner/karabiner.json codex/config.toml; do
    case "$config" in
        karabiner/*) target="$home/.config/$config" ;;
        codex/*) target="$home/.$config" ;;
    esac
    cmp -s "$ROOT_DIR/$config" "$target"
    test ! -L "$target"
done
test "$(stat -f '%Lp' "$home/.secrets")" = 600

echo "TEST: rerun reuses packages and existing files"
brew_calls="$(wc -l < "$TEST_DIR/brew.log")"
run_setup "$home" "$home/xdg" --no-shell-change
test "$(wc -l < "$TEST_DIR/brew.log")" = "$brew_calls"
test ! -e "$home/.config/karabiner/karabiner.json.backup"
test ! -e "$home/.codex/config.toml.backup"
test ! -e "$home/xdg/nvim/init.lua.backup"

echo "TEST: Neovim uses ~/.config with no XDG config directory"
default_home="$TEST_DIR/default-home"
mkdir "$default_home"
run_setup "$default_home" "" --no-shell-change
test "$(readlink "$default_home/.config/nvim/init.lua")" = "$ROOT_DIR/nvim/init.lua"
test "$(readlink "$default_home/.config/nvim/lua")" = "$ROOT_DIR/nvim/lua"

echo "TEST: safe commit blocks and redacts credentials"
repo="$TEST_DIR/git-repo"
git init -q "$repo"
printf '%s=%s\n' 'password' 'redaction-test-value' > "$repo/config.txt"
git -C "$repo" add config.txt
status=0
output="$(cd "$repo" && bash "$ROOT_DIR/codex/scripts/safe_commit.sh" 2>&1)" || status=$?
test "$status" = 1
[[ "$output" == *config.txt:1* && "$output" != *redaction-test-value* ]]

echo "TEST: Neovim LSP configuration executes"
REPO_DIR="$ROOT_DIR" NVIM_LOG_FILE="$TEST_DIR/nvim.log" XDG_STATE_HOME="$TEST_DIR/state" \
    nvim --headless -u NONE -i NONE -n -l "$ROOT_DIR/tests/nvim_lsp_spec.lua"

echo "All setup tests passed."
