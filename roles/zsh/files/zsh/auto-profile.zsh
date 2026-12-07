# Directory-based profile switching: personal / generic work / per-client.
#
# Client env vars follow a naming convention instead of a hardcoded table -
# a directory ~/Projects/Clients/<slug>/ maps to AWS profile "<slug>" and
# kubeconfig ~/.kube/<slug>-config. Adding a new client is just `mkdir
# ~/Projects/Clients/<slug>` (+ matching AWS/kube profiles if needed) - no
# dotfiles change required. Git identity per client is separate and lives
# in roles/git (git_clients in group_vars/all.yml + Proton Pass).

export CLIENTS_PROJECTS_DIR="$HOME/Projects/Clients"
export PERSONAL_PROJECTS_DIR="$HOME/Projects/Personal"

export WORK_AZURE_SUBSCRIPTION_ID="${WORK_AZURE_SUB:-}"
export WORK_AWS_PROFILE="work"
export WORK_KUBECONFIG="$HOME/.kube/work-config"
export WORK_PROJECTS_DIR="$HOME/Projects/Work"

if [[ "$(uname)" == "Darwin" ]]; then
  export CLIENTS_NAS="/Volumes/home/Projects/Clients"
  export PERSONAL_NAS="/Volumes/home"
  export WORK_NAS="/Volumes/home/Projects/Work"
fi
if [[ "$(uname)" == "Linux" ]]; then
  export CLIENTS_NAS="/mnt/nas/Projects/Clients"
  export PERSONAL_NAS="/mnt/nas"
  export WORK_NAS="/mnt/nas/Projects/Work"
fi

function use-client() {
  local client="$1"
  export CURRENT_PROFILE="$client"
  export PROJECTS_DIR="$CLIENTS_PROJECTS_DIR/$client"
  export DOTNET_CLI_TELEMETRY_OPTOUT="1"
  export AZURE_SUBSCRIPTION_ID="$WORK_AZURE_SUBSCRIPTION_ID"
  export AWS_PROFILE="$client"
  export KUBECONFIG="$HOME/.kube/${client}-config"
}

function use-work() {
  export CURRENT_PROFILE="work"
  export PROJECTS_DIR="$WORK_PROJECTS_DIR"
  export DOTNET_CLI_TELEMETRY_OPTOUT="1"
  export AZURE_SUBSCRIPTION_ID="$WORK_AZURE_SUBSCRIPTION_ID"
  export AWS_PROFILE="$WORK_AWS_PROFILE"
  export KUBECONFIG="$WORK_KUBECONFIG"
}

function use-personal() {
  export CURRENT_PROFILE="personal"
  export PROJECTS_DIR="$PERSONAL_PROJECTS_DIR"
  unset DOTNET_CLI_TELEMETRY_OPTOUT
  unset AZURE_SUBSCRIPTION_ID
  unset AWS_PROFILE
  unset KUBECONFIG
}

function chpwd_profile() {
  if [[ "$PWD" == "$CLIENTS_PROJECTS_DIR/"* ]]; then
    local client="${PWD#$CLIENTS_PROJECTS_DIR/}"
    client="${client%%/*}"
    if [[ -n "$client" && "$CURRENT_PROFILE" != "$client" ]]; then
      use-client "$client" >/dev/null
    fi
  elif [[ "$PWD" == "$WORK_PROJECTS_DIR"* ]]; then
    if [[ "$CURRENT_PROFILE" != "work" ]]; then
      use-work >/dev/null
    fi
  else
    if [[ "$CURRENT_PROFILE" != "personal" ]]; then
      use-personal >/dev/null
    fi
  fi
}

autoload -U add-zsh-hook
add-zsh-hook chpwd chpwd_profile

chpwd_profile
