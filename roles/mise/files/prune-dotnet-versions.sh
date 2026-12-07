#!/usr/bin/env bash
# Keep only the newest patch per major version in mise's shared dotnet root.
#
# mise's dotnet backend installs every SDK into one shared dotnet-root and
# exposes each version as a symlink under installs/dotnet/. `mise prune` and
# `mise upgrade`'s auto-prune skip symlinked installs, so superseded SDKs,
# runtimes and dangling version links pile up. This does that cleanup instead.
# Prints one line per removal, so empty output means nothing changed.
set -euo pipefail

data_dir="${MISE_DATA_DIR:-$HOME/.local/share/mise}"
root="$data_dir/dotnet-root"
installs="$data_dir/installs/dotnet"

# Remove every version dir in $1 except the newest per major version.
prune_dir() {
  local dir="$1" prev_major="" ver major
  [ -d "$dir" ] || return 0
  for ver in $(cd "$dir" && printf '%s\n' * | grep -E '^[0-9]+\.[0-9]+\.[0-9]+$' | sort -rV); do
    major="${ver%%.*}"
    if [ "$major" = "$prev_major" ]; then
      rm -rf "${dir:?}/$ver"
      echo "removed ${dir#"$root"/}/$ver"
    fi
    prev_major="$major"
  done
}

if [ -d "$root" ]; then
  prune_dir "$root/sdk"
  prune_dir "$root/host/fxr"
  for framework in "$root"/shared/*/; do
    prune_dir "${framework%/}"
  done
fi

if [ -d "$installs" ]; then
  # Full-version links (e.g. 10.0.401) whose SDK is gone. They point at the
  # shared root, which still exists, so check the SDK dir explicitly.
  for link in "$installs"/*; do
    name="${link##*/}"
    if [ -L "$link" ] && [[ "$name" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] && [ ! -d "$root/sdk/$name" ]; then
      rm -f "$link"
      echo "removed installs/dotnet/$name"
    fi
  done
  # Alias links (8, 8.0, latest, global) left dangling by the above.
  for link in "$installs"/*; do
    if [ -L "$link" ] && [ ! -e "$link" ]; then
      rm -f "$link"
      echo "removed installs/dotnet/${link##*/}"
    fi
  done
fi
