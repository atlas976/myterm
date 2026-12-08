# myterm

A macOS dotfiles setup for Rex, Zsh, Neovim, AeroSpace, Karabiner-Elements, and Codex. It includes a Gruvbox Dark theme, Powerlevel10k, fzf, Meslo Nerd Font, and Vorssaint.

## Setup

Clone the repository or use an existing checkout, then run setup from its root.

```bash
git clone https://github.com/atlas976/myterm.git
cd myterm
./setup.sh
```

- `./setup.sh --dry-run` previews commands and destinations.
- `./setup.sh --no-shell-change` applies dotfiles without changing the login shell.

Setup installs Homebrew when needed and installs missing tools. It links the dotfiles into your home directory and backs up replaced files and symlinks with a `.backup` suffix. Karabiner and Codex settings are copied. Identical configurations are reused on rerun. Keep the checkout in place so the links continue to work.

Powerlevel10k is installed at a pinned commit when absent. Existing installations are reused. The Codex setup applies `codex/config.toml`, links the global instructions and safe commit helper, and installs the repository's skills. A fresh setup creates a private `~/.secrets` template. Existing secrets paths stay untouched.

Setup prints progress and errors in the terminal.

## macOS Apps

- **Rex** uses `${XDG_CONFIG_HOME:-$HOME/.config}/rex`. After running `./setup.sh` on a new Mac, open Rex and run **Apply myterm Appearance** from the command palette (`Cmd+Shift+P`). This one-time step saves Gruvbox Dark, MesloLGS NF at 20 pt, and a block cursor in the local app settings. `Option+C` opens the fzf directory picker in Zsh.
- **Karabiner-Elements** may request an administrator password for its keyboard driver. Open the app and follow its prompts for background services, extensions, and input permissions. Caps Lock acts as Escape when tapped and `Cmd+Option+Ctrl` when held.
- **AeroSpace** needs Accessibility permission. Use separate Spaces for displays and disable Stage Manager.
- **Vorssaint** prompts for the permissions needed by the utilities you select. Karabiner handles the Super key and AeroSpace handles window layout.
- **Vivaldi** uses `Option+Cmd+H` for Hide Others by default. Change it in System Settings → Keyboard → Keyboard Shortcuts → App Shortcuts if it interferes with AeroSpace navigation.

### AeroSpace

| Workspace | Apps |
| --- | --- |
| 1 | Vivaldi |
| 2 | Communication apps |
| 3 | Rex |
| 4 | Spotify |
| 5 | Other windows |

Vorssaint utility windows float on the current workspace.

Hold Caps Lock and use `1–9` to switch workspaces or `H/J/K/L` to focus in a direction. Add Shift to move the window. Use `F` for fullscreen, `Shift+Space` for floating, and `,` for accordion layout.

## Neovim

- `<Space>e` toggles the file tree and `<Space>E` opens its shortcut help.
- `<Space>sf` finds files, `<Space>sg` searches text, and `<Space><Space>` switches buffers.
- `<Space>f` formats the current buffer.
- For completion and Copilot suggestions, `Tab` selects the next suggestion, `Cmd+Y` accepts it, and `Esc Esc` dismisses it.
- `:Lazy restore` installs the locked plugin versions.
- Use `:mycp enable` to enable Copilot and `:mycp disable` to disable it. The setting persists across Neovim restarts. Use `:mycp toggle` to switch it and `:mycp status` to check it. For first-time authentication, run `:Copilot auth`.

### mini.nvim shortcuts

In Normal mode, mini.surround provides these commands. Follow each command with the relevant text object or surrounding character.

| Shortcut | Action |
| --- | --- |
| `sa` | Add a surrounding, for example `saiw)` wraps the current word in parentheses. |
| `sd` | Delete a surrounding, for example `sd)` removes surrounding parentheses. |
| `sr` | Replace a surrounding, for example `sr)"` changes parentheses to double quotes. |
| `sf` / `sF` | Find a surrounding to the right / left. |
| `sh` | Highlight a surrounding. |

For `sd`, `sr`, `sf`, `sF`, and `sh`, add `n` or `l` after the command to search for the next or previous surrounding.

mini.ai extends text objects used with operators such as `d` and `c`. Use `a` or `i` for around or inside, `aa` or `ii` for the next object, and `al` or `il` for the previous object. For example, `di)` deletes inside parentheses and `cii)` changes the inside of the next parentheses. `g[` and `g]` move to the left or right edge of a text object.

mini.pairs automatically completes matching brackets and quotes in Insert mode.

Mason installs VHDL LS and VHDL Style Guide for VHDL diagnostics and formatting. VHDL Style Guide requires Python 3 with pip and venv support. For cross-file analysis, add a `vhdl_ls.toml` file at the project root and map sources to libraries.

```toml
[libraries]
work.files = ["**/*.vhd", "**/*.vhdl"]
```

## Verification

The local tests use a temporary home and simulated Homebrew commands. GitHub Actions also runs the actual setup and a rerun on macOS.

```bash
for script in setup.sh tests/*.sh codex/scripts/*.sh; do
    bash -n "$script" || exit
done
shellcheck setup.sh tests/*.sh codex/scripts/*.sh
bash tests/run_setup_tests.sh
```
