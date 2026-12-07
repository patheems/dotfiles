#!/usr/bin/env bash
# shellcheck shell=bash
# shellcheck disable=SC2034

set -e

##############################################################################
# Color Definitions (Catppuccin Macchiato)
##############################################################################
NC='\033[0m'
BOLD='\033[1m'

# Catppuccin Macchiato colors
CAT_FLAMINGO='\033[38;2;240;198;198m'
CAT_ROSEWATER='\033[38;2;244;219;214m'
CAT_PINK='\033[38;2;245;189;230m'
CAT_MAUVE='\033[38;2;198;160;246m'
CAT_RED='\033[38;2;237;135;150m'
CAT_MAROON='\033[38;2;238;153;160m'
CAT_PEACH='\033[38;2;245;169;127m'
CAT_YELLOW='\033[38;2;238;212;159m'
CAT_GREEN='\033[38;2;166;218;149m'
CAT_TEAL='\033[38;2;139;213;202m'
CAT_SKY='\033[38;2;145;215;227m'
CAT_SAPPHIRE='\033[38;2;125;196;228m'
CAT_BLUE='\033[38;2;138;173;244m'
CAT_LAVENDER='\033[38;2;183;189;248m'
CAT_TEXT='\033[38;2;202;211;245m'
CAT_SUBTEXT1='\033[38;2;184;192;224m'
CAT_SUBTEXT0='\033[38;2;165;173;203m'
CAT_OVERLAY2='\033[38;2;147;154;183m'
CAT_OVERLAY1='\033[38;2;128;135;162m'
CAT_OVERLAY0='\033[38;2;110;115;141m'
CAT_SURFACE2='\033[38;2;91;96;120m'
CAT_SURFACE1='\033[38;2;73;77;100m'
CAT_SURFACE0='\033[38;2;54;58;79m'
CAT_BASE='\033[38;2;36;39;58m'
CAT_MANTLE='\033[38;2;30;32;48m'
CAT_CRUST='\033[38;2;24;25;38m'

# Legacy mappings
RED="$CAT_RED"
GREEN="$CAT_GREEN"
YELLOW="$CAT_YELLOW"
BLUE="$CAT_BLUE"
PURPLE="$CAT_MAUVE"
CYAN="$CAT_TEAL"
WHITE="$CAT_TEXT"

# Emoji codes
CHECK_MARK="${GREEN}\xE2\x9C\x94${NC}"
X_MARK="${RED}\xE2\x9C\x96${NC}"
ARROW="${CAT_SAPPHIRE}\xE2\x96\xB6${NC}"
CLOCK="${GREEN}\xE2\x8C\x9B${NC}"
WARNING="${YELLOW}\xF0\x9F\x9A\xA8${NC}"

##############################################################################
# Configuration
##############################################################################
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
DOTFILES_LOG="$HOME/.dotfiles.log"
IS_FIRST_RUN="$HOME/.dotfiles_run"
DOTFILES_VERSION="1.0.0"
SPINNER_PID=""
SPINNER_FILE=""
TASK=""

# Repository configuration
DOTFILES_REPO="https://github.com/patheems/dotfiles.git"
DOTFILES_DIR="$HOME/.dotfiles"

##############################################################################
# Check for tput (required for cursor control)
##############################################################################
if ! command -v tput &> /dev/null; then
  echo -e "${CAT_RED}Error: 'tput' is required but not found.${NC}"
  echo -e "${CAT_SUBTEXT1}Please install ncurses (Ubuntu: apt install ncurses-bin, Arch: pacman -S ncurses)${NC}"
  exit 1
fi

##############################################################################
# Cleanup / Signal Handling
##############################################################################

# Stop spinner by removing sentinel file - no kill/signal needed (bash 3.2 safe)
_stop_spinner() {
  if [[ -n "$SPINNER_FILE" ]] && [[ -f "$SPINNER_FILE" ]]; then
    rm -f "$SPINNER_FILE"
    sleep 0.1  # Give the spinner loop time to notice and exit cleanly
    SPINNER_PID=""
    SPINNER_FILE=""
  fi
}

cleanup() {
  _stop_spinner
  tput cnorm 2>/dev/null
}

_signal_handler() {
  _stop_spinner
  tput cnorm 2>/dev/null
  exit 130  # Standard exit code for Ctrl+C
}

# Set traps separately to avoid bash 3.2 signal re-raising bug
trap cleanup EXIT
trap _signal_handler INT TERM

##############################################################################
# Spinner Animation System (bash 3.2 compatible - sentinel file approach)
##############################################################################

# Spinner watches a sentinel file and exits cleanly when it's deleted.
# This avoids kill/signal entirely, fixing the SIGTERM warning on macOS bash 3.2.
_spinner() {
  local task_text="$1"
  local sentinel_file="$2"
  local chars=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
  local delay=0.08

  tput civis
  tput sc

  while [[ -f "$sentinel_file" ]]; do
    for char in "${chars[@]}"; do
      [[ ! -f "$sentinel_file" ]] && break
      tput rc
      tput el
      printf "${CAT_OVERLAY1} [${CAT_SAPPHIRE}${char}${CAT_OVERLAY1}]  ${CAT_TEXT}${task_text}" >&2
      sleep "$delay"
    done
  done

  exit 0  # Clean exit, no signals
}

# Start a new task with spinner
__task() {
  # Complete previous task first if running
  if [[ -n "$TASK" ]] && [[ -n "$SPINNER_PID" ]]; then
    _task_done
  fi

  TASK="$1"

  # Create sentinel file - spinner exits when this file is deleted
  SPINNER_FILE="$(mktemp /tmp/.dotfiles_spinner_XXXXXX)"

  _spinner "$TASK" "$SPINNER_FILE" &
  SPINNER_PID=$!

  { disown "$SPINNER_PID"; } 2>/dev/null
}

# _cmd performs commands with error checking
_cmd() {
  if ! [[ -f "$DOTFILES_LOG" ]]; then
    touch "$DOTFILES_LOG"
  fi
  > "$DOTFILES_LOG"

  if eval "$1" 1> /dev/null 2> "$DOTFILES_LOG"; then
    return 0
  else
    _stop_spinner
    tput cnorm

    printf "\r\033[K${CAT_RED} [✗]  ${CAT_TEXT}${TASK}${NC}\n"

    local line
    while read -r line; do
      printf "      ${CAT_MAROON}%s${NC}\n" "$line"
    done < "$DOTFILES_LOG"
    printf "\n"

    rm -f "$DOTFILES_LOG"
    exit 1
  fi
}

_clear_task() {
  TASK=""
}

_task_done() {
  _stop_spinner
  tput cnorm
  printf "\r\033[K${CAT_GREEN} [✓]  ${CAT_TEXT}${TASK}\n"
  _clear_task
}

##############################################################################
# Help and Version Functions
##############################################################################

show_help() {
  echo -e "${CAT_SAPPHIRE}Dotfiles${NC} - Ansible-based machine provisioning"
  echo ""
  echo -e "${CAT_BLUE}USAGE:${NC}"
  echo "    ./bin/install.sh [OPTIONS]"
  echo ""
  echo -e "${CAT_BLUE}OPTIONS:${NC}"
  echo -e "    ${CAT_GREEN}-h, --help${NC}              Show this help message"
  echo -e "    ${CAT_GREEN}--version${NC}               Show version information"
  echo -e "    ${CAT_GREEN}-d, --dry-run${NC}           Preview changes without applying"
  echo -e "    ${CAT_GREEN}-v, --verbose${NC}           Enable verbose Ansible output"
  echo -e "    ${CAT_GREEN}--skip-deps${NC}             Skip dependency installation"
  echo -e "    ${CAT_GREEN}--no-clone${NC}              Don't clone/update from git (use local files)"
  echo -e "    ${CAT_GREEN}-t, --tags TAGS${NC}         Install only matching roles - by exact role name or by"
  echo -e "                              category/tag from that role's meta/manifest.yml (same"
  echo -e "                              tags ./bin/cleanup.sh --tags and --list-tags use)"
  echo -e "    ${CAT_GREEN}--no-ask-become-pass${NC}    Skip the sudo password prompt (CI/containers with passwordless sudo only)"
  echo ""
  echo -e "${CAT_BLUE}EXAMPLES:${NC}"
  echo -e "    ${CAT_SUBTEXT1}# Full installation${NC}"
  echo "    ./bin/install.sh"
  echo ""
  echo -e "    ${CAT_SUBTEXT1}# Dry run (preview only)${NC}"
  echo "    ./bin/install.sh --dry-run"
  echo ""
  echo -e "    ${CAT_SUBTEXT1}# Install specific roles (by name)${NC}"
  echo "    ./bin/install.sh --tags git,mise,docker"
  echo ""
  echo -e "    ${CAT_SUBTEXT1}# Install by category/tag (see ./bin/cleanup.sh --list-tags)${NC}"
  echo "    ./bin/install.sh --tags proton,storage"
  echo ""
  echo -e "    ${CAT_SUBTEXT1}# Skip dependency checks${NC}"
  echo "    ./bin/install.sh --skip-deps"
  echo ""
  echo -e "    ${CAT_SUBTEXT1}# Use local files (no git pull)${NC}"
  echo "    ./bin/install.sh --no-clone"
  echo ""
}

show_version() {
  local git_hash=""
  if [[ -d "$PROJECT_DIR/.git" ]]; then
    git_hash=$(git -C "$PROJECT_DIR" rev-parse --short HEAD 2>/dev/null || echo "unknown")
  fi
  echo -e "${CAT_SAPPHIRE}Dotfiles${NC} version ${CAT_GREEN}${DOTFILES_VERSION}${NC} (${CAT_SUBTEXT1}${git_hash}${NC})"
}

##############################################################################
# OS Detection
##############################################################################

detect_os() {
  if [ -f /etc/os-release ]; then
    source /etc/os-release
    echo "$ID"
  else
    echo "$(uname -s | tr '[:upper:]' '[:lower:]')"
  fi
}

##############################################################################
# Command Exists Helper
##############################################################################

command_exists() {
  command -v "$1" >/dev/null 2>&1
}

##############################################################################
# OS-Specific Setup Functions
##############################################################################

ubuntu_setup() {
  __task "🔧  Updating package lists"
  _cmd "sudo apt-get update"
  _task_done

  __task "📦  Installing dependencies (git, python3, pip, ansible)"
  _cmd "sudo apt-get install -y git python3 python3-pip software-properties-common"
  _task_done

  if ! command_exists ansible; then
    __task "Adding Ansible PPA and installing Ansible"
    _cmd "sudo apt-add-repository --yes --update ppa:ansible/ansible"
    _cmd "sudo apt-get install -y ansible"
    _task_done
  fi
}

arch_setup() {
  __task "🔧  Updating package database"
  _cmd "sudo pacman -Sy"
  _task_done

  __task "📦  Installing dependencies (git, python, ansible)"
  _cmd "sudo pacman -S --noconfirm git python python-pip ansible"
  _task_done
}

fedora_setup() {
  __task "📦  Installing dependencies (git, python3, ansible)"
  _cmd "sudo dnf install -y git python3 python3-pip ansible"
  _task_done
}

macos_setup() {
  # Check for Xcode Command Line Tools
  if ! xcode-select -p &> /dev/null; then
    __task "📦  Installing Xcode Command Line Tools"
    _cmd "xcode-select --install"
    _task_done
    echo -e "${YELLOW}Please complete Xcode Command Line Tools installation and run this script again.${NC}"
    exit 0
  fi

  # Install Homebrew
  if ! command_exists brew; then
    # Interactive (prompts "Press RETURN to continue" and a sudo password),
    # so run it directly rather than through _cmd, which hides stdout/stderr
    # behind the spinner - the prompts would still block on stdin but be
    # invisible, making the script look hung forever instead of just waiting
    # on input. Same reasoning as the pass-cli login step below.
    echo ""
    echo -e "${CAT_TEAL}Installing Homebrew...${NC}"
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

    # Add Homebrew to PATH for Apple Silicon
    if [[ -f "/opt/homebrew/bin/brew" ]]; then
      eval "$(/opt/homebrew/bin/brew shellenv)"
    fi
  else
    __task "Homebrew already installed"
    _task_done
  fi

  # Refresh the formula/cask index before anything gets installed
  __task "📦  Updating Homebrew"
  _cmd "brew update"
  _task_done

  # Install Ansible
  if ! command_exists ansible; then
    __task "📦  Installing Ansible via Homebrew"
    _cmd "brew install ansible"
    _task_done
  else
    __task "Ansible already installed"
    _task_done
  fi

  # Upgrade bash from 3.2 to modern version
  if [[ "$(bash --version | head -1)" == *"version 3"* ]]; then
    __task "Upgrading bash (macOS ships outdated bash 3.2)"
    _cmd "brew install bash"
    _task_done
  fi

  # Proton Pass CLI (optional secrets manager backing this dotfiles setup -
  # see group_vars/all.yml's `pp:` block). Asked here, once, so accepting it
  # doesn't require a second ./bin/install.sh run just to pick up secrets -
  # unlike Homebrew/Ansible above this is opt-in, not a hard requirement, so
  # it's a prompt rather than an unconditional install. Skipped outright on
  # a non-interactive stdin (e.g. --no-ask-become-pass/CI runs) rather than
  # hanging on `read`.
  if ! command_exists pass-cli; then
    if [[ -t 0 ]]; then
      echo ""
      read -r -p "$(echo -e "${CAT_SAPPHIRE}?${NC} Use Proton Pass CLI for secrets management (git email, SSH keys, etc)? [Y/n] ")" use_protonpass
      case "$use_protonpass" in
        [nN]*)
          echo -e "${CAT_SUBTEXT1}Skipping Proton Pass CLI - roles/git, roles/ssh, and roles/system will fall back to placeholder values until it's installed and 'pass-cli login' has run.${NC}"
          ;;
        *)
          __task "📦  Installing Proton Pass CLI"
          _cmd "brew install proton-pass-cli"
          _task_done

          # Interactive (may open a browser / prompt for 2FA), so run it
          # directly rather than through _cmd, which hides stdin/stdout
          # behind the spinner and would make login impossible. Guarded by
          # `if` so a declined/failed login (non-zero exit) doesn't trip
          # `set -e` and abort the rest of the script.
          echo ""
          echo -e "${CAT_TEAL}Authenticating Proton Pass CLI...${NC}"
          if pass-cli login; then
            echo -e "${CAT_GREEN}Proton Pass CLI authenticated.${NC}"
          else
            echo -e "${CAT_YELLOW}Proton Pass CLI login didn't complete - run 'pass-cli login' manually before secrets are available.${NC}"
          fi
          ;;
      esac
    fi
  else
    __task "Proton Pass CLI already installed"
    _task_done
  fi
}

##############################################################################
# Ansible Galaxy Requirements
##############################################################################

update_ansible_galaxy() {
  local base_dir="$PROJECT_DIR"

  if [[ "$SKIP_CLONE" != "true" ]] && [[ -d "$DOTFILES_DIR" ]]; then
    base_dir="$DOTFILES_DIR"
  fi

  local requirements_file="${base_dir}/requirements.yml"

  if [[ -f "$requirements_file" ]]; then
    __task "📦  Installing Ansible Galaxy requirements"
    _cmd "ansible-galaxy install -r \"$requirements_file\""
    _task_done
  fi
}

##############################################################################
# Git Repository Management
##############################################################################

setup_dotfiles_repo() {
  if [[ "$SKIP_CLONE" == "true" ]]; then
    __task "Skipping git clone/update (using local files)"
    _task_done
    return
  fi

  if ! [[ -d "$DOTFILES_DIR" ]]; then
    __task "Cloning dotfiles repository (This may take a minute)"
    _cmd "git clone --quiet \"$DOTFILES_REPO\" \"$DOTFILES_DIR\""
    _task_done
  else
    __task "Updating dotfiles repository"
    _cmd "git -C \"$DOTFILES_DIR\" pull --quiet"
    _task_done
  fi
}

##############################################################################
# Project Structure Verification
##############################################################################

verify_structure() {
  __task "Verifying project structure"

  local required_dirs=(
    "roles"
    "playbooks"
    "group_vars"
    "bin"
  )

  local required_files=(
    "ansible.cfg"
    "hosts"
    "group_vars/all.yml"
    "playbooks/main.yml"
  )

  local missing=0
  local base_dir="$PROJECT_DIR"

  # If we cloned to DOTFILES_DIR, check there instead
  if [[ "$SKIP_CLONE" != "true" ]] && [[ -d "$DOTFILES_DIR" ]]; then
    base_dir="$DOTFILES_DIR"
  fi

  for dir in "${required_dirs[@]}"; do
    if [[ ! -d "${base_dir}/${dir}" ]]; then
      echo -e "${CAT_RED}Missing directory: ${dir}${NC}"
      missing=$((missing + 1))
    fi
  done

  for file in "${required_files[@]}"; do
    if [[ ! -f "${base_dir}/${file}" ]]; then
      echo -e "${CAT_RED}Missing file: ${file}${NC}"
      missing=$((missing + 1))
    fi
  done

  if [[ $missing -gt 0 ]]; then
    _task_done
    echo -e "${CAT_RED}Project structure verification failed ($missing missing items)${NC}"
    exit 1
  fi

  _task_done
}

##############################################################################
# Banner
##############################################################################

print_banner() {
  echo ""
  echo -e "${CAT_SAPPHIRE}              .${NC}"
  echo -e "${CAT_SAPPHIRE}             .:${NC}"
  echo -e "${CAT_SAPPHIRE}            .::${NC}"
  echo -e "${CAT_SAPPHIRE}          .::::${NC}"
  echo -e "${CAT_SAPPHIRE}        .::::::${NC}"
  echo -e "${CAT_SAPPHIRE}       .::::${NC}${CAT_RED}'nn.${NC}"
  echo -e "${CAT_SAPPHIRE}     .::::${NC}${CAT_RED}'nnnn.${NC}"
  echo -e "${CAT_SAPPHIRE}    .::::${NC}${CAT_RED}'nnnnnn.${NC}"
  echo -e "${CAT_SAPPHIRE}  .::::${NC}${CAT_RED}::.'nnnnn.${NC}"
  echo -e "${CAT_SAPPHIRE} .::::${NC}${CAT_RED}:::::::::'${NC}"
  echo ""
  echo -e "${CAT_LAVENDER}    ╔═╗┌┐┌┌─┐┬┌┐ ┬  ┌─┐  ╔╦╗┌─┐┌┬┐┌─┐┬┬  ┌─┐┌─┐${NC}"
  echo -e "${CAT_LAVENDER}    ╠═╣│││└─┐│├┴┐│  ├┤    ║║│ │ │ ├┤ ││  ├┤ └─┐${NC}"
  echo -e "${CAT_LAVENDER}    ╩ ╩┘└┘└─┘┴└─┘┴─┘└─┘  ═╩╝└─┘ ┴ └  ┴┴─┘└─┘└─┘${NC}"
  echo ""
  echo -e "${CAT_SUBTEXT1}    Automated development environment setup${NC}"
  echo ""
}

##############################################################################
# Argument Parsing
##############################################################################

parse_arguments() {
  DRY_RUN=""
  VERBOSE=""
  SKIP_DEPS="false"
  SKIP_CLONE="false"
  ASK_BECOME_PASS="true"
  ANSIBLE_TAGS=""
  ANSIBLE_EXTRA_ARGS=()

  while [[ $# -gt 0 ]]; do
    case $1 in
      -h|--help)
        show_help
        exit 0
        ;;
      -i|--version)
        show_version
        exit 0
        ;;
      -d|--dry-run)
        DRY_RUN="--check"
        shift
        ;;
      -v|--verbose)
        VERBOSE="-vv"
        shift
        ;;
      -sd|--skip-deps)
        SKIP_DEPS="true"
        shift
        ;;
      -nc|--no-clone)
        SKIP_CLONE="true"
        shift
        ;;
      -t|--tags)
        ANSIBLE_TAGS="$2"
        shift 2
        ;;
      --no-ask-become-pass)
        # For unattended runs (CI, disposable containers) where sudo is
        # already known passwordless - see bin/CLAUDE.md. Real interactive
        # use should never need this; --ask-become-pass stays the default.
        ASK_BECOME_PASS="false"
        shift
        ;;
      *)
        ANSIBLE_EXTRA_ARGS+=("$1")
        shift
        ;;
    esac
  done
}

##############################################################################
# Run Ansible Playbook
##############################################################################

run_ansible() {
  local playbook_dir="$PROJECT_DIR"
  
  # If we cloned to DOTFILES_DIR, run from there
  if [[ "$SKIP_CLONE" != "true" ]] && [[ -d "$DOTFILES_DIR" ]]; then
    playbook_dir="$DOTFILES_DIR"
  fi

  __task "Running Ansible playbook"
  _task_done

  echo ""
  if [[ -n "$DRY_RUN" ]]; then
    echo -e "${CAT_YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${CAT_YELLOW}   DRY-RUN MODE - No changes will be made${NC}"
    echo -e "${CAT_YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo ""
  fi

  pushd "$playbook_dir" > /dev/null

  # Build command as array - safe with spaces, no eval needed
  local -a ansible_cmd=("ansible-playbook" "playbooks/main.yml")
  [[ -n "$DRY_RUN" ]]                    && ansible_cmd+=("$DRY_RUN")
  [[ -n "$VERBOSE" ]]                    && ansible_cmd+=("$VERBOSE")
  [[ -n "$ANSIBLE_TAGS" ]]               && ansible_cmd+=("--tags" "$ANSIBLE_TAGS")
  [[ ${#ANSIBLE_EXTRA_ARGS[@]} -gt 0 ]]  && ansible_cmd+=("${ANSIBLE_EXTRA_ARGS[@]}")
  [[ "$ASK_BECOME_PASS" == "true" ]]     && ansible_cmd+=("--ask-become-pass")

  "${ansible_cmd[@]}"

  popd > /dev/null
}

##############################################################################
# Main Installation Flow
##############################################################################

main() {
  # Parse arguments first
  parse_arguments "$@"

  print_banner

  echo -e "${CAT_TEXT}Starting machine provisioning...${NC}"
  echo -e "${CAT_SUBTEXT1}Project directory: ${PROJECT_DIR}${NC}"
  
  local detected_os
  detected_os="$(detect_os)"
  echo -e "${CAT_SUBTEXT1}Operating System: ${detected_os}${NC}"
  echo ""

  # Install dependencies unless skipped
  if [[ "${SKIP_DEPS}" == "false" ]]; then
    __task "Loading setup for detected OS: $detected_os"
    _task_done

    case $detected_os in
      ubuntu)
        ubuntu_setup
        ;;
      arch)
        arch_setup
        ;;
      fedora)
        fedora_setup
        ;;
      darwin)
        macos_setup
        ;;
      *)
        echo -e "${CAT_RED}Unsupported OS: $detected_os${NC}"
        exit 1
        ;;
    esac
    echo ""
  else
    __task "Skipping dependency installation"
    _task_done
    echo ""
  fi

  # Setup git repository (clone or update)
  setup_dotfiles_repo
  echo ""

  # Verify structure
  verify_structure
  echo ""

  # Update Ansible Galaxy requirements
  update_ansible_galaxy
  echo ""

  # Run Ansible playbook
  run_ansible

  # Show completion message
  echo ""
  if [[ -z "$DRY_RUN" ]]; then
    echo -e "${CAT_GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${CAT_GREEN}  ${CHECK_MARK} Installation completed successfully!${NC}"
    echo -e "${CAT_GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
  else
    echo -e "${CAT_YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${CAT_YELLOW}  ${WARNING} Dry-run completed (no changes made)${NC}"
    echo -e "${CAT_YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
  fi

  # First run message
  if ! [[ -f "$IS_FIRST_RUN" ]] && [[ -z "$DRY_RUN" ]]; then
    echo ""
    echo -e "${CHECK_MARK} ${CAT_GREEN}🎉 Machine provisioning complete!${NC}"
    echo ""
    echo -e "${ARROW} ${CAT_TEAL}Next steps:${NC}"
    echo -e "   1. Review installed roles: ${CAT_LAVENDER}./bin/cleanup.sh --list${NC}"
    echo -e "   2. Customize settings: ${CAT_LAVENDER}nvim $PROJECT_DIR/group_vars/all.yml${NC}"
    echo -e "   3. Apply changes anytime: ${CAT_LAVENDER}./bin/install.sh${NC}"
    echo ""
    echo -e "${ARROW} ${CAT_TEAL}Some changes may require a shell restart or reboot.${NC}"
    echo -e "${ARROW} ${CAT_TEAL}Terminal.app profile: fully quit (${CAT_LAVENDER}⌘Q${CAT_TEAL}) and reopen Terminal - the running instance keeps its old default profile cached and won't pick up the new one from just a new window.${NC}"
    echo ""
    touch "$IS_FIRST_RUN"
  fi
}

##############################################################################
# Run Main
##############################################################################

main "$@"

# vi:ft=shv