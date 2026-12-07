# Vi Mode Configuration

# Enable vi keybindings
bindkey -v

# Makes switching modes quicker
export KEYTIMEOUT=1

# Trigger cursor shape changes when switching modes
export VI_MODE_SET_CURSOR=true

# ANSI cursor escape codes:
# \e[0 q: Reset to the default cursor style
# \e[1 q: Blinking block cursor
# \e[2 q: Steady block cursor (non-blinking)
# \e[3 q: Blinking underline cursor
# \e[4 q: Steady underline cursor (non-blinking)
# \e[5 q: Blinking bar cursor
# \e[6 q: Steady bar cursor (non-blinking)

# Gets called every time the keymap changes (insert <-> normal mode)
function zle-keymap-select {
  if [[ ${KEYMAP} == vicmd ]]; then
    echo -ne '\e[2 q' # block
  else
    echo -ne '\e[6 q' # beam
  fi
}
zle -N zle-keymap-select

# Runs once when a new ZLE session starts
zle-line-init() {
  zle -K viins # initiate 'vi insert' as keymap
  echo -ne '\e[6 q'
}
zle -N zle-line-init
echo -ne '\e[6 q' # Use beam shape cursor on startup

# Yank to the system clipboard
function vi-yank-xclip {
  zle vi-yank
  echo "$CUTBUFFER" | pbcopy -i
}
zle -N vi-yank-xclip
bindkey -M vicmd 'y' vi-yank-xclip

# Press 'v' in normal mode to launch editor with current line
autoload edit-command-line
zle -N edit-command-line
bindkey -M vicmd v edit-command-line

# Additional keybindings
bindkey '^p' history-search-backward
bindkey '^n' history-search-forward
bindkey '^[[3~' delete-char