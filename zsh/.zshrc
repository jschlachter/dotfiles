# =========================================================
# History
# =========================================================

HISTFILE="$XDG_STATE_HOME/zsh/history"
HISTSIZE=100000
SAVEHIST=100000

setopt APPEND_HISTORY
setopt SHARE_HISTORY
setopt HIST_IGNORE_DUPS
setopt HIST_IGNORE_SPACE
setopt HIST_EXPIRE_DUPS_FIRST
setopt HIST_FIND_NO_DUPS

# ========================================================
# Disable underline
# ========================================================
(( ${+ZSH_HIGHLIGHT_STYLES} )) || typeset -A ZSH_HIGHLIGHT_STYLES
ZSH_HIGHLIGHT_STYLES[path]=none
ZSH_HIGHLIGHT_STYLES[path_prefix]=none

# =========================================================
# Shell behaviour
# =========================================================

setopt AUTOCD
setopt NOBEEP
setopt NUMERIC_GLOB_SORT  # sort file10 after file9, not after file1

# =========================================================
# Smart directory navigation & lf
# =========================================================

# LF_ICONS=$(cat ~/.config/lf/icons | tr '\n' ':')
# export LF_ICONS

# Initialize zoxide
(( $+commands[zoxide] )) && eval "$(zoxide init zsh)"


# Plugin root: Homebrew's share dir on macOS (no slow `brew --prefix`), /usr/share on Linux
if [[ "$OSTYPE" == darwin* ]]; then
  if [[ -n "$HOMEBREW_PREFIX" ]]; then
    ZSH_PLUGIN_ROOT="$HOMEBREW_PREFIX/share"
  elif [[ -d /opt/homebrew ]]; then
    ZSH_PLUGIN_ROOT="/opt/homebrew/share"   # Apple Silicon
  else
    ZSH_PLUGIN_ROOT="/usr/local/share"      # Intel
  fi
else
  ZSH_PLUGIN_ROOT="/usr/share"              # Fedora / Ubuntu
fi

# Activate syntax highlighting
if [[ -f "$ZSH_PLUGIN_ROOT/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" ]]; then
  source "$ZSH_PLUGIN_ROOT/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
fi

# Activate auto suggestions
if [[ -f "$ZSH_PLUGIN_ROOT/zsh-autosuggestions/zsh-autosuggestions.zsh" ]]; then
  source "$ZSH_PLUGIN_ROOT/zsh-autosuggestions/zsh-autosuggestions.zsh"
fi

# =========================================================
# Completion
# =========================================================

# Load completion system
autoload -Uz compinit

# Initialize completion with cached metadata file
compinit -d "$XDG_CACHE_HOME/zsh/zcompdump"

# Enable interactive completion menu selection
zstyle ':completion:*' menu select

# Make completion case-insensitive
# Example: "doc" can complete to "Documents"
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'  # lowercase input matches upper and lower

# =========================================================
# Fuzzy finder
# =========================================================

# macOS / Homebrew (Apple Silicon)
if [[ -f /opt/homebrew/opt/fzf/shell/key-bindings.zsh ]]; then
  source /opt/homebrew/opt/fzf/shell/key-bindings.zsh
  source /opt/homebrew/opt/fzf/shell/completion.zsh
fi

# Ubuntu
if [[ -f /usr/share/doc/fzf/examples/key-bindings.zsh ]]; then
  source /usr/share/doc/fzf/examples/key-bindings.zsh
  source /usr/share/doc/fzf/examples/completion.zsh
fi

# Fedora
if [[ -f /usr/share/fzf/shell/key-bindings.zsh ]]; then
  source /usr/share/fzf/shell/key-bindings.zsh
  source /usr/share/fzf/shell/completion.zsh
fi

# =========================================================
# Modular Config Files
# =========================================================

# fzf configuration
source "$ZDOTDIR/fzf.zsh"

# Aliases
source "$ZDOTDIR/aliases.zsh"

# Custom keybindings
source "$ZDOTDIR/bindings.zsh"

# Plugins and plugin manager
source "$ZDOTDIR/plugins.zsh"

# Prompt/theme
source "$ZDOTDIR/prompt.zsh"

# =========================================================
# PNPM
# =========================================================
export PNPM_HOME="$XDG_DATA_HOME/pnpm"
typeset -U path  # keep PATH entries unique
path=("$PNPM_HOME/bin" "$PNPM_HOME" $path)

#export PNPM_HOME = "$HOME/Library/pnpm"
#case ":$PATH:" in
#  *":$PNPM_HOME:"*) ;;
#  *) export PATH="$PNPM_HOME:$PATH" ;;
#esac

# =========================================================
# Node / NVM
# =========================================================
# Works with a git/curl install (~/.nvm, any OS) or Homebrew's nvm (macOS).
# Prefer an existing ~/.nvm; otherwise fall back to the XDG location.
if [[ -z "$NVM_DIR" ]]; then
  if [[ -d "$HOME/.nvm" || ! -d "$XDG_CONFIG_HOME/nvm" ]]; then
    export NVM_DIR="$HOME/.nvm"
  else
    export NVM_DIR="$XDG_CONFIG_HOME/nvm"
  fi
fi

() {
  local brew_nvm=""
  if [[ "$OSTYPE" == darwin* ]]; then
    local prefix
    for prefix in "$HOMEBREW_PREFIX" /opt/homebrew /usr/local; do
      [[ -n "$prefix" && -s "$prefix/opt/nvm/nvm.sh" ]] && { brew_nvm="$prefix/opt/nvm"; break; }
    done
  fi

  if [[ -s "$NVM_DIR/nvm.sh" ]]; then
    source "$NVM_DIR/nvm.sh"
    [[ -s "$NVM_DIR/bash_completion" ]] && source "$NVM_DIR/bash_completion"
  elif [[ -n "$brew_nvm" ]]; then
    [[ -d "$NVM_DIR" ]] || mkdir -p "$NVM_DIR"   # Homebrew nvm needs NVM_DIR to exist
    source "$brew_nvm/nvm.sh"
    [[ -s "$brew_nvm/etc/bash_completion.d/nvm" ]] && source "$brew_nvm/etc/bash_completion.d/nvm"
  fi
}
