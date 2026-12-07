#!/usr/bin/env bash
# shellcheck shell=bash
# shellcheck disable=SC2034

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

# Catppuccin Macchiato color codes
NC='\033[0m'
BOLD='\033[1m'

# Catppuccin Macchiato colors
CAT_FLAMINGO='\033[38;2;240;198;198m'   # #f0c6c6
CAT_ROSEWATER='\033[38;2;244;219;214m'  # #f4dbd6
CAT_PINK='\033[38;2;245;189;230m'       # #f5bde6
CAT_MAUVE='\033[38;2;198;160;246m'      # #c6a0f6
CAT_RED='\033[38;2;237;135;150m'        # #ed8796
CAT_MAROON='\033[38;2;238;153;160m'     # #ee99a0
CAT_PEACH='\033[38;2;245;169;127m'      # #f5a97f
CAT_YELLOW='\033[38;2;238;212;159m'     # #eed49f
CAT_GREEN='\033[38;2;166;218;149m'      # #a6da95
CAT_TEAL='\033[38;2;139;213;202m'       # #8bd5ca
CAT_SKY='\033[38;2;145;215;227m'        # #91d7e3
CAT_SAPPHIRE='\033[38;2;125;196;228m'   # #7dc4e4
CAT_BLUE='\033[38;2;138;173;244m'       # #8aadf4
CAT_LAVENDER='\033[38;2;183;189;248m'   # #b7bdf8
CAT_TEXT='\033[38;2;202;211;245m'       # #cad3f5
CAT_SUBTEXT1='\033[38;2;184;192;224m'   # #b8c0e0
CAT_SUBTEXT0='\033[38;2;165;173;203m'   # #a5adcb
CAT_OVERLAY2='\033[38;2;147;154;183m'   # #939ab7
CAT_OVERLAY1='\033[38;2;128;135;162m'   # #8087a2
CAT_OVERLAY0='\033[38;2;110;115;141m'   # #6e738d
CAT_SURFACE2='\033[38;2;91;96;120m'     # #5b6078
CAT_SURFACE1='\033[38;2;73;77;100m'     # #494d64
CAT_SURFACE0='\033[38;2;54;58;79m'      # #363a4f
CAT_BASE='\033[38;2;36;39;58m'          # #24273a
CAT_MANTLE='\033[38;2;30;32;48m'        # #1e2030
CAT_CRUST='\033[38;2;24;25;38m'         # #181926

# Colors
RED="$CAT_RED"
GREEN="$CAT_GREEN"
YELLOW="$CAT_YELLOW"
BLUE="$CAT_BLUE"
PURPLE="$CAT_MAUVE"
CYAN="$CAT_TEAL"
WHITE="$CAT_TEXT"
ORANGE="$CAT_PEACH"

usage() {
    local script
    script="$(basename "$0")"
    echo -e "${CAT_SAPPHIRE}Dotfiles${NC} - Ansible-based role cleanup"
    echo -e ""
    echo -e "${CYAN}Usage:${NC} ${script} [OPTIONS]"
    echo -e ""
    echo -e "${CYAN}Description:${NC}"
    echo -e "    Cleanup installed roles. Roles starting with underscore (_) are"
    echo -e "    automatically excluded from all operations."
    echo -e ""
    echo -e "${CYAN}Options:${NC}"
    echo -e "    ${YELLOW}-a, --all${NC}              Cleanup all roles (excluding underscore-prefixed)"
    echo -e "    ${YELLOW}-r, --role ROLE${NC}        Cleanup specific role"
    echo -e "    ${YELLOW}-t, --tags TAG1,TAG2${NC}   Cleanup roles matching tags"
    echo -e "    ${YELLOW}-l, --list${NC}             List all available roles"
    echo -e "    ${YELLOW}-L, --list-tags${NC}        List all available tags"
    echo -e "    ${YELLOW}-d, --dry-run${NC}          Show what would be cleaned up without doing it"
    echo -e "    ${YELLOW}-y, --yes${NC}              Skip confirmation prompt"
    echo -e "    ${YELLOW}-v, --verbose${NC}          Show verbose output"
    echo -e "    ${YELLOW}-h, --help${NC}             Show this help message"
    echo -e ""
    echo -e "${CYAN}Examples:${NC}"
    echo -e ""
    echo -e "    ${BLUE}# List all available roles${NC}"
    echo -e "    ${script} --list"
    echo -e ""
    echo -e "    ${BLUE}# List all available tags${NC}"
    echo -e "    ${script} --list-tags"
    echo -e ""
    echo -e "    ${BLUE}# Cleanup everything (with confirmation)${NC}"
    echo -e "    ${script} --all"
    echo -e ""
    echo -e "    ${BLUE}# Cleanup everything without confirmation${NC}"
    echo -e "    ${script} --all --yes"
    echo -e ""
    echo -e "    ${BLUE}# Cleanup only mise role${NC}"
    echo -e "    ${script} --role mise"
    echo -e ""
    echo -e "    ${BLUE}# Cleanup all GUI applications${NC}"
    echo -e "    ${script} --tags gui"
    echo -e ""
    echo -e "    ${BLUE}# Cleanup GUI browsers only${NC}"
    echo -e "    ${script} --tags browser,gui"
    echo -e ""
    echo -e "    ${BLUE}# Cleanup all cloud tools${NC}"
    echo -e "    ${script} --tags cloud"
    echo -e ""
    echo -e "    ${BLUE}# Preview docker cleanup without executing${NC}"
    echo -e "    ${script} --role docker --dry-run"
    echo -e ""
    echo -e "    ${BLUE}# Preview all GUI cleanup with verbose output${NC}"
    echo -e "    ${script} --tags gui --dry-run --verbose"
    echo -e ""
    echo -e "    ${BLUE}# Cleanup development tools${NC}"
    echo -e "    ${script} --tags dev"
    echo -e ""
    echo -e "    ${BLUE}# Cleanup fonts${NC}"
    echo -e "    ${script} --tags fonts"
    echo -e ""
    echo -e "${CYAN}Notes:${NC}"
    echo -e "    â¢ Roles in directories starting with underscore (_) are automatically skipped"
    echo -e "    â¢ The cleanup respects the 'cleanup_enabled' flag in each role's roles/<name>/meta/manifest.yml"
    echo -e "    â¢ Use --dry-run to preview changes before executing"
    echo -e "    â¢ Use --yes to skip confirmation prompts (useful for scripts)"
    echo -e ""
    exit 1
}

list_roles() {
    echo -e "${GREEN}=== Available Roles ===${NC}\n"

    if [[ -d "${PROJECT_DIR}/roles" ]]; then
        echo -e "${CYAN}Enabled Roles:${NC}"

        # Cleanup metadata lives per-role in roles/<name>/meta/manifest.yml, not
        # in a central group_vars/all.yml catalog - see AGENTS.md.
        for role in "${PROJECT_DIR}"/roles/*/; do
            role_name=$(basename "$role")
            if [[ ! "$role_name" =~ ^_ ]]; then
                description="No cleanup manifest (not cleanup-eligible)"
                category=""
                cleanup_enabled="false"

                meta_file="${role}meta/manifest.yml"
                if [[ -f "$meta_file" ]]; then
                    # `|| true` matters here: with `set -euo pipefail`, a bare
                    # `var=$(grep -m1 ... | sed ...)` assignment aborts the whole
                    # script the moment grep finds no match (e.g. google-chrome
                    # has no cleanup_enabled line on purpose) - not shielded by
                    # being inside this `if`, since the failure is one level down.
                    description=$(grep -m1 '^description:' "$meta_file" | sed 's/^description: *"\(.*\)"[[:space:]]*$/\1/' || true)
                    category=$(grep -m1 '^category:' "$meta_file" | sed 's/^category: *"\(.*\)"[[:space:]]*$/\1/' || true)
                    cleanup_enabled=$(grep -m1 '^cleanup_enabled:' "$meta_file" | awk '{print $2}' || true)

                    [[ -z "$description" ]] && description="No description"
                    [[ -z "$cleanup_enabled" ]] && cleanup_enabled="false"
                fi

                cleanup_status=""
                if [[ "$cleanup_enabled" == "true" ]]; then
                    cleanup_status=" ${GREEN}[cleanup: ✓]${NC}"
                else
                    cleanup_status=" ${RED}[cleanup: ✗]${NC}"
                fi

                if [[ -n "$category" ]]; then
                    echo -e "  ${YELLOW}${role_name}${NC} [${category}]${cleanup_status} - ${description}"
                else
                    echo -e "  ${YELLOW}${role_name}${NC}${cleanup_status} - ${description}"
                fi
            fi
        done

        # mise-managed tools have no roles/<name>/ directory of their own by
        # design (see AGENTS.md) - their cleanup metadata lives in
        # roles/mise/meta/manifest.yml's mise_managed_tools list instead.
        mise_meta="${PROJECT_DIR}/roles/mise/meta/manifest.yml"
        if [[ -f "$mise_meta" ]]; then
            echo -e "\n${CYAN}Mise-managed tools (roles/mise/meta/manifest.yml):${NC}"
            # Per-tool cleanup_enabled defaults to true but can be overridden
            # to false (e.g. starship, zoxide - unguarded `eval` at zsh
            # startup, see AGENTS.md) - must read it per tool, not assume
            # every entry is cleanup-eligible just because it's in the list.
            # playbooks/cleanup.yml's ansible-side merge honors the same
            # per-tool override; keep both readers in sync.
            awk '
                /^mise_managed_tools:/ { flag=1; next }
                flag && /^  - name:/ {
                    if (name != "") { print name "\t" ((enabled == "false") ? "false" : "true") }
                    sub(/^  - name: */, "")
                    name = $0
                    enabled = ""
                    next
                }
                flag && /cleanup_enabled:/ {
                    sub(/.*cleanup_enabled: */, "")
                    enabled = $0
                    next
                }
                END { if (name != "") print name "\t" ((enabled == "false") ? "false" : "true") }
            ' "$mise_meta" | \
            while IFS=$'\t' read -r tool_name tool_enabled; do
                if [[ "$tool_enabled" == "true" ]]; then
                    echo -e "  ${YELLOW}${tool_name}${NC} ${GREEN}[cleanup: ✓]${NC} - mise-managed"
                else
                    echo -e "  ${YELLOW}${tool_name}${NC} ${RED}[cleanup: ✗]${NC} - mise-managed (guarded)"
                fi
            done
        fi

        echo -e "\n${CYAN}Disabled Roles (underscore-prefixed):${NC}"
        disabled_count=0
        for role in "${PROJECT_DIR}"/roles/_*/; do
            if [[ -d "$role" ]]; then
                role_name=$(basename "$role")
                echo -e "  ${RED}${role_name}${NC} (skipped)"
                ((disabled_count++))
            fi
        done
        
        if [[ $disabled_count -eq 0 ]]; then
            echo -e "  ${CYAN}(none)${NC}"
        fi
    else
        echo -e "${RED}Error: roles/ directory not found${NC}"
    fi
    exit 0
}

list_tags() {
    echo -e "${GREEN}=== Available Tags ===${NC}\n"

    # Tags live in each role's roles/<name>/meta/manifest.yml (and
    # roles/mise/meta/manifest.yml for mise-managed tools), not in a central
    # group_vars/all.yml catalog - see AGENTS.md.
    if ! grep -rq 'tags:' --include=manifest.yml "${PROJECT_DIR}/roles" 2>/dev/null; then
        echo -e "${RED}Error: no roles/*/meta/manifest.yml files with tags found${NC}"
        exit 1
    fi

    # Extract all tags and count them
    grep -rh 'tags:' --include=manifest.yml "${PROJECT_DIR}/roles" | \
        sed 's/.*tags: *\[\([^]]*\)\].*/\1/' | \
        tr ',' '\n' | \
        sed 's/^[[:space:]]*//;s/[[:space:]]*$//' | \
        sort | uniq -c | sort -rn | \
        while read -r count tag; do
            echo -e "  ${YELLOW}${tag}${NC} (${count} roles)"
        done

    exit 0
}

# Parse arguments
CLEANUP_MODE=""
CLEANUP_ROLE=""
CLEANUP_TAGS=""
DRY_RUN=""
SKIP_CONFIRM=""
VERBOSE=""

while [[ $# -gt 0 ]]; do
    case $1 in
        -a|--all)
            CLEANUP_MODE="all"
            shift
            ;;
        -r|--role)
            CLEANUP_MODE="role"
            CLEANUP_ROLE="$2"
            shift 2
            ;;
        -t|--tags)
            CLEANUP_MODE="tags"
            CLEANUP_TAGS="$2"
            shift 2
            ;;
        -l|--list)
            list_roles
            ;;
        -L|--list-tags)
            list_tags
            ;;
        -d|--dry-run)
            DRY_RUN="--check"
            shift
            ;;
        -y|--yes)
            SKIP_CONFIRM="true"
            shift
            ;;
        -v|--verbose)
            VERBOSE="-vv"
            shift
            ;;
        -h|--help)
            usage
            ;;
        *)
            echo -e "${RED}Error: Unknown option $1${NC}"
            usage
            ;;
    esac
done

# Validate required parameters
if [[ -z "$CLEANUP_MODE" ]]; then
    if [[ -n "$DRY_RUN" ]]; then
        echo -e "${RED}Error: --dry-run requires a cleanup mode${NC}"
        echo -e "${WHITE}  e.g. $(basename "$0") --all --dry-run${NC}"
        echo -e "${WHITE}       $(basename "$0") --role mise --dry-run${NC}"
        echo -e "${WHITE}       $(basename "$0") --tags cloud --dry-run${NC}\n"
    else
        echo -e "${RED}Error: You must specify a cleanup mode${NC}\n"
    fi
    usage
fi

run_cleanup() {
    # Build command as array - safe with spaces in paths, no eval needed
    if [[ -n "$CLEANUP_TAGS" ]]; then
        IFS=',' read -ra TAG_ARRAY <<< "$CLEANUP_TAGS"
        TAGS_YAML="["
        for i in "${!TAG_ARRAY[@]}"; do
            [[ $i -gt 0 ]] && TAGS_YAML+=","
            TAGS_YAML+="'${TAG_ARRAY[$i]}'"
        done
        TAGS_YAML+="]"
    fi

    if [[ -n "$DRY_RUN" ]]; then
        echo -e "${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
        echo -e "${YELLOW}   DRY-RUN MODE - No changes will be made${NC}"
        echo -e "${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
        echo ""
    fi

    # Execute from project directory so ansible.cfg and inventory are resolved correctly
    pushd "$PROJECT_DIR" > /dev/null

    local -a ansible_cmd=("ansible-playbook" "playbooks/cleanup.yml")
    ansible_cmd+=(-e "_cleanup_mode=${CLEANUP_MODE}")
    [[ -n "$CLEANUP_ROLE" ]]  && ansible_cmd+=(-e "_cleanup_role=${CLEANUP_ROLE}")
    [[ -n "$CLEANUP_TAGS" ]]  && ansible_cmd+=(-e "_cleanup_tags=${TAGS_YAML}")
    [[ -n "$DRY_RUN" ]]       && ansible_cmd+=("$DRY_RUN")
    [[ -n "$VERBOSE" ]]       && ansible_cmd+=("$VERBOSE")
    [[ -n "$SKIP_CONFIRM" ]]  && ansible_cmd+=(-e '{"_skip_confirmation": true}')

    echo -e "${GREEN}Executing cleanup...${NC}"
    echo -e "${CYAN}Command:${NC} ${ansible_cmd[*]}\n"
    "${ansible_cmd[@]}" --ask-become-pass

    popd > /dev/null

    # Show completion message
    if [[ -z "$DRY_RUN" ]]; then
        echo -e "\n${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
        echo -e "${GREEN}   ✓ Cleanup completed successfully${NC}"
        echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    else
        echo -e "\n${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
        echo -e "${YELLOW}   ⓘ Dry-run completed (no changes made)${NC}"
        echo -e "${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    fi
}

run_cleanup