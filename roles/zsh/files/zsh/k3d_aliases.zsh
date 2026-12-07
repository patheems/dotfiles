if [ -x "$(command -v k3d)" ]; then
  source <(k3d completion zsh)
fi

# All aliases below run through k3dctl (k3d_functions.zsh), not k3d
# directly, so every invocation echoes the real command first.

# k3d cluster aliases
alias k3cc='k3dctl cluster create'
alias k3cd='k3dctl cluster delete'
alias k3ce='k3dctl cluster edit'
alias k3cl='k3dctl cluster list'
alias k3cs='k3dctl cluster start'
alias k3cp='k3dctl cluster stop'

# k3d config aliases
alias k3ci='k3dctl config init'
alias k3cm='k3dctl config migrate'

# k3d image aliases
alias k3ii='k3dctl image import'

# k3d kubeconfig aliases
alias k3kg='k3dctl kubeconfig get'
alias k3km='k3dctl kubeconfig merge'

# k3d node aliases
alias k3nc='k3dctl node create'
alias k3nd='k3dctl node delete'
alias k3ne='k3dctl node edit'
alias k3nl='k3dctl node list'
alias k3ns='k3dctl node start'
alias k3np='k3dctl node stop'

# k3d registry aliases
alias k3rc='k3dctl registry create'
alias k3rd='k3dctl registry delete'
alias k3rl='k3dctl registry list'

# k3d version alias
alias k3v='k3dctl version'

# k3d help alias
alias k3h='k3dctl help'
