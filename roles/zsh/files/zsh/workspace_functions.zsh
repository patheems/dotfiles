# Projects live as herdr workspaces inside the single herdr that runs in the
# WezTerm 'agents' workspace. `proj` (shell) and the WezTerm project picker
# (ALT+a, ALT+w) both go through _proj_open, which only talks to herdr's socket
# API, so it also works without a terminal (WezTerm runs it via `zsh -c`).

# _proj_open <dir>: refresh the jbcontext index in the background, then focus
# the herdr workspace for <dir>, creating it if needed. Its label is
# "<Category>/<project>", e.g. "Work/foo".
_proj_open() {
    local dir="${1:A}"
    local label="${dir:h:t}/${dir:t}"

    [[ -d "$dir" ]] || { echo "proj: no such directory: $dir" >&2; return 1; }

    # Index JetBrains projects (.idea) and git repos so agents can search
    # them through jbcontext
    if (( $+commands[jbcontext] )) && { [[ -d "$dir/.idea" ]] || git -C "$dir" rev-parse --is-inside-work-tree &>/dev/null; }; then
        jbcontext index --silent --project-path "$dir" &>/dev/null &!
    fi

    (( $+commands[herdr] )) || { echo "proj: herdr not installed" >&2; return 1; }
    (( $+commands[jq] )) || { echo "proj: jq not installed" >&2; return 1; }

    # The agents workspace starts herdr when it is first opened, so give
    # it a few seconds to come up
    local list i
    for i in {1..20}; do
        list=$(herdr workspace list 2>/dev/null) && break
        list=""
        sleep 0.5
    done
    if [[ -z "$list" ]]; then
        echo "proj: herdr isn't running - open the agents workspace first" >&2
        return 1
    fi

    # Match the full label, or just the folder name for workspaces created by hand
    local id
    id=$(jq -r --arg l "$label" --arg n "${dir:t}" \
        'first(.result.workspaces[] | select(.label == $l or .label == $n) | .workspace_id) // empty' <<<"$list")

    if [[ -n "$id" ]]; then
        herdr workspace focus "$id" >/dev/null
    else
        herdr workspace create --cwd "$dir" --label "$label" --focus >/dev/null
    fi
}

# proj [project]: open a project as a herdr workspace. With no argument it
# uses the current folder. A name that isn't an exact match opens fzf.
proj() {
    local base="${PROJECTS_DIR:-$HOME/Projects}" dir="$PWD"

    if [[ -n "$1" ]]; then
        local -a matches=( "$base"/{Clients,Personal,Work}/"$1"(N/) )
        if (( ${#matches} == 1 )); then
            dir=$matches[1]
        elif (( $+commands[fzf] )); then
            dir=$(print -l "$base"/{Clients,Personal,Work}/*(N/) \
                | fzf --query="$1" --select-1 --exit-0) || return 1
        else
            echo "proj: '$1' not found or ambiguous under $base" >&2
            return 1
        fi
    fi

    _proj_open "$dir" && echo "proj: opened ${dir:h:t}/${dir:t} in herdr (WezTerm 'agents' workspace)"
}
