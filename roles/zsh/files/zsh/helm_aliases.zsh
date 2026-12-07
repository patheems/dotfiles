if [ -x "$(command -v helm)" ]; then
  source <(helm completion zsh)
fi

# All aliases below run through helmctl (helm_functions.zsh), not helm
# directly, so every invocation echoes the real command first.
alias h='helmctl'
alias hin='helmctl install'
alias hun='helmctl uninstall'
alias hse='helmctl search'
alias hup='helmctl upgrade'
alias hra='helmctl repo add'
alias hrl='helmctl repo list'
alias hru='helmctl repo update'
