# Syntax Highlighting Configuration

# Load Catppuccin theme if available
ZSH_HIGHLIGHT_DIR="$HOME/.config/zsh/zsh-syntax-highlighting"
if [ -d "$ZSH_HIGHLIGHT_DIR" ]; then
    source "$ZSH_HIGHLIGHT_DIR/catppuccin_macchiato-zsh-syntax-highlighting.zsh"
fi

# Disable underline
(( ${+ZSH_HIGHLIGHT_STYLES} )) || typeset -A ZSH_HIGHLIGHT_STYLES
ZSH_HIGHLIGHT_STYLES[path]=none
ZSH_HIGHLIGHT_STYLES[path_prefix]=none