# Containers (subset of the oh-my-zsh docker plugin aliases)
alias dps='docker ps'
alias dpsa='docker ps -a'
alias dr='docker container run'
alias drit='docker container run -it'
alias dst='docker container start'
alias dstp='docker container stop'
alias drs='docker container restart'
alias drm='docker container rm'
alias 'drm!'='docker container rm -f'
alias dlo='docker container logs'
alias dxc='docker container exec'
alias dxcit='docker container exec -it'
alias dsts='docker stats'

# Images
alias dbl='docker build'
alias dils='docker image ls'
alias dirm='docker image rm'
alias dpu='docker pull'

# Volumes and networks
alias dvls='docker volume ls'
alias dnls='docker network ls'

# Compose (plugin form; the standalone docker-compose binary stays for podman compose)
alias dco='docker compose'
alias dcup='docker compose up'
alias dcupd='docker compose up -d'
alias dcupb='docker compose up --build'
alias dcupdb='docker compose up -d --build'
alias dcdn='docker compose down'
alias dcps='docker compose ps'
alias dcl='docker compose logs'
alias dclf='docker compose logs -f'
alias dce='docker compose exec'
alias dcr='docker compose run --rm'
alias dcb='docker compose build'
alias dcpull='docker compose pull'
alias dcrestart='docker compose restart'
alias dcstop='docker compose stop'
alias dcstart='docker compose start'

# Cleanup
alias dcprune='docker container prune'
alias dvprune='docker volume prune'
alias dnprune='docker network prune'
alias dprune='docker rmi $(docker images --filter "dangling=true" -q --no-trunc)'
alias dsysprune='docker system prune -af'
