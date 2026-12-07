# Echoes the real helm command before running it, so a helm_aliases.zsh
# alias like `hin` shows "+ helm install" instead of running silently -
# same idea as kctl() in k8s_functions.zsh. A separate name (not
# `function helm()`) deliberately avoids shadowing the real `helm` binary.
function helmctl() {
  echo "+ helm $*"
  command helm "$@"
}

function hrau() {
  if [[ -z "$1" || -z "$2" ]]; then
    echo "Usage: hrau <repo-name> <repo-url>"
    return 1
  fi

  helmctl repo add "$1" "$2" && helmctl repo update "$1"
}
