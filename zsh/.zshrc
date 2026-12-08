# --- Base Zsh configuration ---

# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

if [[ -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) export PATH="$HOME/.local/bin:$PATH" ;;
esac

autoload -Uz compinit
compinit

HISTFILE="${HISTFILE:-$HOME/.zsh_history}"
HISTSIZE=100000
SAVEHIST=50000
setopt SHARE_HISTORY HIST_IGNORE_DUPS

if command -v zoxide > /dev/null; then
  eval "$(zoxide init zsh)"
fi

if command -v brew > /dev/null; then
  myterm_autosuggestions="$(brew --prefix)/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
  if [[ -r "$myterm_autosuggestions" ]]; then
    source "$myterm_autosuggestions"
  fi
  unset myterm_autosuggestions
fi

# Disable Powerlevel10k configuration wizard to ensure it never fires automatically.
export POWERLEVEL9K_DISABLE_CONFIGURATION_WIZARD=true

# Load Powerlevel10k when it was installed by setup.
if [[ -r ~/.powerlevel10k/powerlevel10k.zsh-theme ]]; then
  source ~/.powerlevel10k/powerlevel10k.zsh-theme
fi

# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

# --- SECRETS & API KEYS ---
if [[ -f ~/.secrets ]]; then
  source ~/.secrets
fi
