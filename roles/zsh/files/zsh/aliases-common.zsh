# Better ls
alias ld='eza --group-directories-first'
alias ls='eza -la --git --icons --group-directories-first'
alias lt='eza --tree --git --icons --level=2'

# Git
alias g='git'
alias ga='git add'
alias gafzf='git ls-files -m -o --exclude-standard | grep -v "__pycache__" | fzf -m --print0 | xargs -0 -o -t git add' # Git add with fzf
alias gb='git branch '
alias gbr='git branch -r'
alias gc='git commit -v'
alias gcanenv='git commit --amend --no-edit --no-verify'
alias gcm='git commit -m'
alias gcmnv='git commit --no-verify -m'
alias gco='git checkout '
alias gcob='git checkout -b '
alias gcofzf='git branch | fzf | xargs git checkout' # Select branch with fzf
alias gd='git diff'
alias gf='git fetch'
alias ggpush='git push origin $(current_branch)'
alias gl='git pull'
alias glgg='git log --graph --max-count=5 --decorate --pretty="oneline"'
alias glo='git pull origin'
alias gm='git merge'
alias gp='git push'
alias gpo='git push origin'
alias gre='git remote'
alias gres='git remote show'
alias grfzf='git diff --name-only | fzf -m --print0 | xargs -0 -o -t git restore' # Git restore with fzf
alias grmfzf='git ls-files -m -o --exclude-standard | fzf -m --print0 | xargs -0 -o -t git rm' # Git rm with fzf
alias grsfzf='git diff --name-only | fzf -m --print0 | xargs -0 -o -t git restore --staged' # Git restore --staged with fzf
alias gs='git status'
alias gss='git status -s'
alias gtd='git tag --delete'
alias gtdr='git tag --delete origin'
alias gup='git fetch && git rebase'

# Lazygit
alias lg="lazygit"

# WezTerm: launch detached from the invoking shell so this terminal
# isn't blocked/held open while WezTerm (and its dev-layout gui-startup) runs.
if [[ "$OSTYPE" == darwin* ]]; then
  wezterm() {
    open -a WezTerm --args "$@"
  }
fi

# System
alias shutdown='sudo shutdown now'
alias restart='sudo reboot'
alias suspend='sudo pm-suspend'
alias sleep='pmset sleepnow'
alias c='clear'
alias e='exit'

alias ..='cd ..'
alias ...='cd ../..'

alias az-login='az login'
alias k9='k9s'

# Mise
alias mup='mise up -b'

alias dn='dotnet'
alias dnr='dotnet run'
alias dnb='dotnet build'
alias bt='btop'

# Folders
alias doc="$HOME/Documents"
alias dow="$HOME/Downloads"