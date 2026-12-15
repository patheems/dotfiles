function gpull-all() {
  for d in ${1:-.}/*/.git(N:h); do
    echo " "
    echo "== ${d:t}"
    if [[ $(git -C "$d" branch --show-current) == main ]]; then
      git -C "$d" pull --ff-only
    else
      git -C "$d" fetch origin main:main
    fi
    echo "== ${d:t} == DONE"
  done
}

function mkcd() {
  mkdir -p "$1" && cd "$1"
}
