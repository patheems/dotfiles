# Interactive shell variables - colors, themes, formatting
# This file is sourced from .zshrc for interactive shells only

# Theme settings
export NVIM_THEME="catppuccin_macchiato"
export STARSHIP_THEME="catppuccin_macchiato"
export WEZTERM_THEME="catppuccin_macchiato"

# Color reset and formatting
export RESTORE='\033[0m'
export NC='\033[0m'
export BOLD='\033[1m'

# Catppuccin Macchiato Base Colors
export CAT_ROSEWATER='\033[38;2;244;219;214m'  # #f4dbd6
export CAT_FLAMINGO='\033[38;2;240;198;198m'   # #f0c6c6
export CAT_PINK='\033[38;2;245;189;230m'       # #f5bde6
export CAT_MAUVE='\033[38;2;198;160;246m'      # #c6a0f6
export CAT_RED='\033[38;2;237;135;150m'        # #ed8796
export CAT_MAROON='\033[38;2;238;153;160m'     # #ee99a0
export CAT_PEACH='\033[38;2;245;169;127m'      # #f5a97f
export CAT_YELLOW='\033[38;2;238;212;159m'     # #eed49f
export CAT_GREEN='\033[38;2;166;218;149m'      # #a6da95
export CAT_TEAL='\033[38;2;139;213;202m'       # #8bd5ca
export CAT_SKY='\033[38;2;145;215;227m'        # #91d7e3
export CAT_SAPPHIRE='\033[38;2;125;196;228m'   # #7dc4e4
export CAT_BLUE='\033[38;2;138;173;244m'       # #8aadf4
export CAT_LAVENDER='\033[38;2;183;189;248m'   # #b7bdf8
export CAT_TEXT='\033[38;2;202;211;245m'       # #cad3f5
export CAT_SUBTEXT1='\033[38;2;184;192;224m'   # #b8c0e0
export CAT_SUBTEXT0='\033[38;2;165;173;203m'   # #a5adcb
export CAT_OVERLAY2='\033[38;2;147;154;183m'   # #939ab7
export CAT_OVERLAY1='\033[38;2;128;135;162m'   # #8087a2
export CAT_OVERLAY0='\033[38;2;110;115;141m'   # #6e738d
export CAT_SURFACE2='\033[38;2;91;96;120m'     # #5b6078
export CAT_SURFACE1='\033[38;2;73;77;100m'     # #494d64
export CAT_SURFACE0='\033[38;2;54;58;79m'      # #363a4f
export CAT_BASE='\033[38;2;36;39;58m'          # #24273a
export CAT_MANTLE='\033[38;2;30;32;48m'        # #1e2030
export CAT_CRUST='\033[38;2;24;25;38m'         # #181926

# Legacy color mappings (for compatibility)
export BLACK="$CAT_CRUST"
export RED="$CAT_RED"
export GREEN="$CAT_GREEN"
export YELLOW="$CAT_YELLOW"
export BLUE="$CAT_BLUE"
export PURPLE="$CAT_MAUVE"
export CYAN="$CAT_TEAL"
export WHITE="$CAT_TEXT"
export LIGHTGRAY="$CAT_SUBTEXT0"

# Light/Bold variants
export LBLACK="$BOLD$CAT_SURFACE0"
export LRED="$BOLD$CAT_RED"
export LGREEN="$BOLD$CAT_GREEN"
export LYELLOW="$BOLD$CAT_YELLOW"
export LBLUE="$BOLD$CAT_BLUE"
export LPURPLE="$BOLD$CAT_MAUVE"
export LCYAN="$BOLD$CAT_TEAL"

# Additional color names
export ORANGE="$CAT_PEACH"
export SEA="$CAT_SAPPHIRE"
export DIM="$CAT_OVERLAY0"
export LIGHT_GREEN="$CAT_GREEN"
export LIGHT_YELLOW="$CAT_YELLOW"
export LIGHT_RED="$CAT_RED"

# Special formatting
export OVERWRITE='\e[1A\e[K'
export COLOR_ESC=$(printf '\033')
export COLOR_BOLD=${COLOR_ESC}$(printf '[1m')

# Emoji codes
export CHECK_MARK="${GREEN}\xE2\x9C\x93${NC}"
export X_MARK="${RED}\xE2\x9C\x96${NC}"
export PIN="${RED}\xF0\x9F\x93\x8C${NC}"
export CLOCK="${GREEN}\xE2\x8C\x9B${NC}"
export ARROW="${SEA}\xE2\x96\xB6${NC}"
export BOOK="${RED}\xF0\x9F\x93\x8B${NC}"
export HOT="${ORANGE}\xF0\x9F\x94\xA5${NC}"
export WARNING="${RED}\xF0\x9F\x9A\xA8${NC}"
export RIGHT_ANGLE="${GREEN}\xE2\x88\x9F${NC}"

# Box drawing characters
export BOX_TOP="╔════════════════════════════════════════════════════════╗"
export BOX_MID="║"
export BOX_BOT="╚════════════════════════════════════════════════════════╝"
export DIVIDER="────────────────────────────────────────────────────────"