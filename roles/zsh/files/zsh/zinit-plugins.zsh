# Plugin Management with Zinit

# Set the directory we want to store zinit and plugins
ZINIT_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}/zinit/zinit.git"

# Download Zinit, if it's not there yet
if [ ! -d "$ZINIT_HOME" ]; then
  mkdir -p "$(dirname $ZINIT_HOME)"
  git clone https://github.com/zdharma-continuum/zinit.git "$ZINIT_HOME"
fi

# Source/Load zinit
source "${ZINIT_HOME}/zinit.zsh"

# Add in zsh plugins
zinit light zsh-users/zsh-syntax-highlighting
zinit light zsh-users/zsh-completions
zinit light zsh-users/zsh-autosuggestions
zinit light Aloxaf/fzf-tab
zinit ice lucid wait'0'; zinit light joshskidmore/zsh-fzf-history-search

# Add in snippets
# async_prompt.zsh must load before git.zsh, otherwise git.zsh's deferred
# registration fails with: _defer_async_git_register: command not found: _omz_register_handler
zinit snippet OMZL::async_prompt.zsh
zinit snippet OMZL::git.zsh
zinit snippet OMZP::globalias
zinit snippet OMZP::sudo
zinit snippet OMZP::command-not-found
# clipboard.zsh provides clipcopy, which copypath and copybuffer need
zinit snippet OMZL::clipboard.zsh
zstyle ':omz:plugins:alias-finder' autoload yes
zinit snippet OMZP::alias-finder
zinit snippet OMZP::copypath
zinit snippet OMZP::copybuffer
zinit snippet OMZP::extract
