# Echoes the real k3d command before running it, so a k3d_aliases.zsh alias
# like `k3dcc` shows "+ k3d cluster create" instead of running silently -
# same idea as kctl() in k8s_functions.zsh. A separate name (not
# `function k3d()`) deliberately avoids shadowing the real `k3d` binary.
function k3dctl() {
  echo "+ k3d $*"
  command k3d "$@"
}
