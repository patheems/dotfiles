# Secrets
[ -f "$HOME/.env" ] && source "$HOME/.env"

# XDG Base Directory Specification
export XDG_CONFIG_HOME="$HOME/.config"
export XDG_CACHE_HOME="$HOME/.cache"
export XDG_DATA_HOME="$HOME/.local/share"
export XDG_STATE_HOME="$HOME/.local/state"

# Locale settings
export LANG="en_US.UTF-8"
export LC_ALL="en_US.UTF-8"
export LC_CTYPE="en_US.UTF-8"

# Editor
export EDITOR="vim"
export VISUAL="vim"
export MANPAGER='vim +Man!'

# Homebrew
if [[ -f "/opt/homebrew/bin/brew" ]] then
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi
export HOMEBREW_NO_AUTO_UPDATE=1

# PATH - user binaries first
export PATH="$HOME/.local/bin:/usr/local/bin:/opt/homebrew/bin:$PATH"

# Build flags (if you compile software from source)
export LDFLAGS="-L/usr/local/opt/zlib/lib -L/usr/local/opt/bzip2/lib"
export CPPFLAGS="-I/usr/local/opt/zlib/include -I/usr/local/opt/bzip2/include"

# Mise - add mise shims to PATH if mise is installed
if command -v mise >/dev/null 2>&1; then
    export PATH="$HOME/.local/share/mise/shims:$PATH"
    # mise merges every installed .NET SDK into this folder; set it here so
    # shim-only contexts (IDEs, non-interactive shells) find the SDKs too.
    export DOTNET_ROOT="$HOME/.local/share/mise/dotnet-root"
fi

# System settings
export DEFAULT_USER="$(whoami)"
export DOTNET_CLI_TELEMETRY_OPTOUT=1

# Tool directories
export DOTFILES="$HOME/.dotfiles"
export GOBIN="$HOME/.local/bin"
export BIN="$HOME/.local/bin"
export MISE_CONFIG_DIR="$HOME/.config/mise"

# Application configs (if used by scripts/non-interactive shells)
export GH_DASH_CONFIG="$HOME/.config/gh-dash/config.yaml"
export CLAUDE_HOME="$HOME/.claude"
export CLAUDE_SETTINGS="$CLAUDE_HOME/settings.json"
export CLAUDE_MEMORY="$CLAUDE_HOME/CLAUDE.md"