#!/usr/bin/env bash
# shellcheck shell=bash
# shellcheck disable=SC2034

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

##############################################################################
# Color Definitions (Catppuccin Macchiato - matches install.sh/cleanup.sh)
##############################################################################
NC='\033[0m'
CAT_RED='\033[38;2;237;135;150m'
CAT_YELLOW='\033[38;2;238;212;159m'
CAT_GREEN='\033[38;2;166;218;149m'
CAT_SAPPHIRE='\033[38;2;125;196;228m'
CAT_LAVENDER='\033[38;2;183;189;248m'
CAT_TEXT='\033[38;2;202;211;245m'
CAT_SUBTEXT1='\033[38;2;184;192;224m'
CAT_OVERLAY1='\033[38;2;128;135;162m'

##############################################################################
# Help
##############################################################################
show_help() {
  echo -e "${CAT_SAPPHIRE}check-brew-drift${NC} - find brew-installed formulae/casks this repo doesn't know about"
  echo ""
  echo -e "${CAT_TEXT}Compares what's actually installed via Homebrew on this machine against"
  echo -e "every roles/<name>/meta/manifest.yml's brew_package/brew_cask/brew_tap"
  echo -e "fields - the same manifests bin/cleanup.sh reads. Formulae already"
  echo -e "managed by mise (roles/mise/meta/manifest.yml) are called out"
  echo -e "separately, since a brew-installed duplicate is the exact PATH-fight"
  echo -e "AGENTS.md warns against.${NC}"
  echo ""
  echo -e "${CAT_LAVENDER}USAGE:${NC}"
  echo "    ./bin/check-brew-drift.sh [OPTIONS]"
  echo ""
  echo -e "${CAT_LAVENDER}OPTIONS:${NC}"
  echo -e "    ${CAT_GREEN}-h, --help${NC}    Show this help message"
  echo ""
  echo -e "${CAT_LAVENDER}EXIT CODES:${NC}"
  echo "    0    Nothing untracked found"
  echo "    1    Untracked formulae/casks/taps found"
  echo "    2    Error (e.g. Homebrew not installed)"
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  show_help
  exit 0
fi

if ! command -v brew &> /dev/null; then
  echo -e "${CAT_RED}Error: Homebrew not found - this only makes sense on a machine with Homebrew.${NC}"
  exit 2
fi

##############################################################################
# Temp files (bash 3.2 has no associative arrays - macOS's stock /bin/bash,
# same constraint install.sh/cleanup.sh already work around - so set
# membership here is done via files + grep -vxFf instead)
##############################################################################
TRACKED_PACKAGES_FILE=$(mktemp)
TRACKED_CASKS_FILE=$(mktemp)
TRACKED_TAPS_FILE=$(mktemp)
MISE_TOOLS_FILE=$(mktemp)
INSTALLED_FORMULAE_FILE=$(mktemp)
INSTALLED_CASKS_FILE=$(mktemp)
INSTALLED_TAPS_FILE=$(mktemp)

cleanup_temp_files() {
  rm -f "$TRACKED_PACKAGES_FILE" "$TRACKED_CASKS_FILE" "$TRACKED_TAPS_FILE" \
        "$MISE_TOOLS_FILE" "$INSTALLED_FORMULAE_FILE" "$INSTALLED_CASKS_FILE" \
        "$INSTALLED_TAPS_FILE"
}
trap cleanup_temp_files EXIT

##############################################################################
# What the repo already knows about
##############################################################################

# Every role's meta/manifest.yml, both single-line ('brew_cask: "x"') and
# list ('brew_cask:\n  - "x"') forms - see roles/fonts/meta/manifest.yml for
# the list form. Includes underscore-prefixed (disabled) roles on purpose:
# a disabled role's packages are still known to the repo, just not
# currently installed by it.
find "${PROJECT_DIR}/roles" -path "*/meta/manifest.yml" -print0 | \
  xargs -0 awk '
    FNR==1 { key="" }
    function emit(kind, val) {
      gsub(/^ *"?/, "", val); gsub(/"? *$/, "", val)
      if (val != "") print kind "\t" val
    }
    /^brew_package:/ { key="package"; rest=$0; sub(/^brew_package: */,"",rest); if (rest!="") { emit(key,rest); key="" } next }
    /^brew_cask:/    { key="cask";    rest=$0; sub(/^brew_cask: */,"",rest);    if (rest!="") { emit(key,rest); key="" } next }
    /^brew_tap:/     { key="tap";     rest=$0; sub(/^brew_tap: */,"",rest);     if (rest!="") { emit(key,rest); key="" } next }
    key && /^  - / { rest=$0; sub(/^  - */,"",rest); emit(key,rest); next }
    { key="" }
  ' 2>/dev/null | \
  while IFS=$'\t' read -r kind name; do
    case "$kind" in
      package) echo "$name" >> "$TRACKED_PACKAGES_FILE" ;;
      cask)    echo "$name" >> "$TRACKED_CASKS_FILE" ;;
      tap)     echo "$name" >> "$TRACKED_TAPS_FILE" ;;
    esac
  done

# roles/mise/meta/manifest.yml's mise_managed_tools list - see AGENTS.md: a
# brew-installed formula that duplicates a mise-managed tool is a PATH
# ownership conflict, not just untracked. Same awk-parsing convention
# bin/cleanup.sh's list_roles()/list_tags() already use for this file -
# not a real YAML parser, just line-scanning for `- name:` entries under
# the mise_managed_tools: key.
mise_manifest="${PROJECT_DIR}/roles/mise/meta/manifest.yml"
if [[ -f "$mise_manifest" ]]; then
  awk '
    /^mise_managed_tools:/ { intools=1; next }
    intools && /^  - name:/ {
      name=$0
      sub(/^  - name: */, "", name)
      gsub(/^ *"?/, "", name); gsub(/"? *$/, "", name)
      print name
    }
  ' "$mise_manifest" > "$MISE_TOOLS_FILE"
fi

##############################################################################
# What's actually installed
##############################################################################

# `brew leaves`, not `brew list --formula`: leaves excludes transitive
# dependencies (openssl, readline, etc. pulled in by other formulae), which
# would otherwise flood this report with noise you never manually installed.
brew leaves > "$INSTALLED_FORMULAE_FILE" 2>/dev/null || true
brew list --cask -1 > "$INSTALLED_CASKS_FILE" 2>/dev/null || true
brew tap > "$INSTALLED_TAPS_FILE" 2>/dev/null || true

##############################################################################
# Diff
##############################################################################
untracked_formulae=$(grep -vxFf "$TRACKED_PACKAGES_FILE" "$INSTALLED_FORMULAE_FILE" 2>/dev/null || true)
untracked_casks=$(grep -vxFf "$TRACKED_CASKS_FILE" "$INSTALLED_CASKS_FILE" 2>/dev/null || true)
untracked_taps=$(grep -vxFf "$TRACKED_TAPS_FILE" "$INSTALLED_TAPS_FILE" 2>/dev/null || true)

found_drift=false

echo -e "${CAT_SAPPHIRE}Checking Homebrew state against roles/*/meta/manifest.yml...${NC}"
echo ""

if [[ -n "$untracked_formulae" ]]; then
  found_drift=true
  echo -e "${CAT_YELLOW}Untracked formulae:${NC}"
  while IFS= read -r name; do
    if [[ -s "$MISE_TOOLS_FILE" ]] && grep -qxF "$name" "$MISE_TOOLS_FILE"; then
      echo -e "  ${CAT_RED}${name}${NC} ${CAT_SUBTEXT1}- already mise-managed (roles/mise/meta/manifest.yml) - consider${NC} ${CAT_LAVENDER}brew uninstall ${name}${NC} ${CAT_SUBTEXT1}instead of a role, see AGENTS.md${NC}"
    else
      echo -e "  ${CAT_YELLOW}${name}${NC}"
    fi
  done <<< "$untracked_formulae"
  echo ""
fi

if [[ -n "$untracked_casks" ]]; then
  found_drift=true
  echo -e "${CAT_YELLOW}Untracked casks:${NC}"
  while IFS= read -r name; do
    echo -e "  ${CAT_YELLOW}${name}${NC}"
  done <<< "$untracked_casks"
  echo ""
fi

if [[ -n "$untracked_taps" ]]; then
  found_drift=true
  echo -e "${CAT_YELLOW}Untracked taps:${NC}"
  while IFS= read -r name; do
    echo -e "  ${CAT_YELLOW}${name}${NC}"
  done <<< "$untracked_taps"
  echo ""
fi

if [[ "$found_drift" == "false" ]]; then
  echo -e "${CAT_GREEN}Nothing untracked - every brew leaf/cask/tap is accounted for.${NC}"
  exit 0
fi

echo -e "${CAT_OVERLAY1}Next steps:${NC}"
echo -e "${CAT_SUBTEXT1}  Keep it permanently  -> add a role (docs/ROLES.md, copy docs/role-template/)${NC}"
echo -e "${CAT_SUBTEXT1}                          or add it to roles/mise/meta/manifest.yml's mise_managed_tools if it's a CLI tool${NC}"
echo -e "${CAT_SUBTEXT1}  One-off / no longer needed -> brew uninstall <name> / brew untap <name>${NC}"
exit 1
