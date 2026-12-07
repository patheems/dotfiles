# Containers (mirrors docker_aliases.zsh; prun/prunit avoid shadowing /usr/bin/pr)
alias pps='podman ps'
alias ppsa='podman ps -a'
alias prun='podman container run'
alias prunit='podman container run -it'
alias pst='podman container start'
alias pstp='podman container stop'
alias prs='podman container restart'
alias prm='podman container rm'
alias 'prm!'='podman container rm -f'
alias plo='podman container logs'
alias pxc='podman container exec'
alias pxcit='podman container exec -it'
alias psts='podman stats'

# Images
alias pbl='podman build'
alias pils='podman image ls'
alias pirm='podman image rm'
alias ppu='podman pull'

# Volumes and networks
alias pvls='podman volume ls'
alias pnls='podman network ls'

# Cleanup
alias pcprune='podman container prune'
alias pvprune='podman volume prune'
alias pnprune='podman network prune'
alias pprune='podman rmi $(podman images --filter "dangling=true" -q --no-trunc)'
alias psysprune='podman system prune -af'
