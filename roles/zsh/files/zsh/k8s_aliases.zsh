if [ -x "$(command -v kubectl)" ]; then
  source <(kubectl completion zsh)
fi

# All aliases below run through kctl (k8s_functions.zsh), not kubectl
# directly, so every invocation echoes the real command first - see the
# comment on kctl() for why it's a separate wrapper name.

alias k='kctl'
alias kc='kctl config use-context'
alias kcc='kctl config current-context'
alias kns='kctl config set-context --current --namespace'
alias kgc='kctl config get-contexts'
alias kgns='kctl get namespaces'
alias kgn='kctl get nodes'
alias kga='kctl get all'
alias kgs='kctl get service'
alias kd='kctl describe'
alias kl='kctl logs'
alias ka='kctl apply'
alias ktp='kctl top pods'
alias kexec='kctl exec -it --'

# Most common aliases from https://github.com/ahmetb/kubectl-aliases
# (curated subset, not the full generated combinatorial list)
alias kg='kctl get'
alias krm='kctl delete'
alias klo='kctl logs -f'
alias kpf='kctl port-forward'
alias krun='kctl run --rm --restart=Never --image-pull-policy=IfNotPresent -i -t'

alias kgpo='kctl get pods'
alias kdpo='kctl describe pods'
alias krmpo='kctl delete pods'

alias kgdep='kctl get deployment'
alias kddep='kctl describe deployment'
alias krmdep='kctl delete deployment'

alias kdsvc='kctl describe service'
alias krmsvc='kctl delete service'

alias kging='kctl get ingress'
alias kding='kctl describe ingress'
alias krming='kctl delete ingress'

alias kgcm='kctl get configmap'
alias kdcm='kctl describe configmap'
alias krmcm='kctl delete configmap'

alias kgsec='kctl get secret'
alias kdsec='kctl describe secret'
alias krmsec='kctl delete secret'

alias kdno='kctl describe nodes'
alias krmns='kctl delete namespaces'
