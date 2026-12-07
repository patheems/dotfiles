#!/usr/bin/env zsh
# Main zsh configuration - sources modular config files

# SSH Session Detection
is_ssh_session() {
  [[ -n "$SSH_CONNECTION" || -n "$SSH_CLIENT" || -n "$SSH_TTY" ]]
}

if is_ssh_session; then
  # REASON: When sshing via ghostty, the remote terminal borks,
  # so we need to set TERM to xterm-256color
  export TERM=xterm-256color
fi

# Load modular configuration files that must load in this order
_dotfiles_core_files=(
  vars.zsh
  history.zsh
  zinit-plugins.zsh
  completions.zsh
  prompt.zsh
  fzf-config.zsh
  syntax-highlighting.zsh
  vi-mode.zsh
)
for config_file in "${_dotfiles_core_files[@]}"; do
  [ -f "$HOME/.config/zsh/$config_file" ] && source "$HOME/.config/zsh/$config_file"
done

# Initialize zoxide (must be after plugins)
unalias zi 2>/dev/null
eval "$(zoxide init zsh)"

# Source every other top-level *.zsh file (aliases/functions, order-independent).
# Anything dropped into ~/.config/zsh/ picks this up automatically - no list to maintain.
for config_file in "$HOME/.config/zsh"/*.zsh(N); do
  case " ${_dotfiles_core_files[*]} " in
    *" ${config_file:t} "*) continue ;;
  esac
  source "$config_file"
done
unset _dotfiles_core_files
