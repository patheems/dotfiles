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

# _proj_list [dir] [depth]: print the project folders. Like the WezTerm picker
# (keybindings.lua), it lists each folder directly under
# ~/Projects/{Clients,Personal,Work}, plus any git repo below it up to three
# levels deep. Plain folders below the top level are searched for repos but
# not listed.
_proj_list() {
    setopt localoptions noglobdots
    local dir depth=${2:-1}
    local -a dirs
    if [[ -n "$1" ]]; then
        dirs=( "$1"/*(N/) )
    else
        dirs=( "$HOME/Projects"/{Clients,Personal,Work}/*(N/) )
    fi
    for dir in $dirs; do
        if [[ -e "$dir/.git" ]]; then
            print -r -- "$dir"
            continue
        fi
        (( depth == 1 )) && print -r -- "$dir"
        (( depth < 3 )) && _proj_list "$dir" $(( depth + 1 ))
    done
}

# proj [project]: open a project as a herdr workspace. With no argument it
# uses the current folder. The name may be a folder name or a trailing path
# (e.g. "acme/repo"); anything that isn't a single exact match opens fzf.
proj() {
    local dir="$PWD"

    if [[ -n "$1" ]]; then
        local -a all=( ${(f)"$(_proj_list)"} )
        local -a matches=( ${(M)all:#*/$1} )
        if (( ${#matches} == 1 )); then
            dir=$matches[1]
        elif (( $+commands[fzf] )); then
            dir=$(print -l $all | fzf --query="$1" --select-1 --exit-0) || return 1
        else
            echo "proj: '$1' not found or ambiguous" >&2
            return 1
        fi
    fi

    _proj_open "$dir" && echo "proj: opened ${dir:h:t}/${dir:t} in herdr (WezTerm 'agents' workspace)"
}
