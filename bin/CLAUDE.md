# bin/ Directory

Three independent bash scripts. `install.sh`/`cleanup.sh` are thin wrappers
around `ansible-playbook`; `check-brew-drift.sh` is local-only, no Ansible
involved. There is no single unified entry point.

## `install.sh` - bootstrap + install

Detects the OS, installs prerequisites (git/python/ansible), optionally
clones/updates the repo, then runs `ansible-playbook playbooks/main.yml`.

Flow (`main()`):
1. `parse_arguments` - flags below, unrecognized args pass through to ansible
2. `print_banner`
3. `detect_os` (`$ID` from `/etc/os-release`, or lowercase `uname -s` as fallback e.g. `darwin`) then the matching `*_setup` function - unless `--skip-deps`
4. `setup_dotfiles_repo` - clone `$DOTFILES_DIR` (`~/.dotfiles`) if absent, else `git pull` - unless `--no-clone`
5. `verify_structure` - checks `roles/`, `playbooks/`, `group_vars/`, `bin/`, `ansible.cfg`, `hosts`, `group_vars/all.yml`, `playbooks/main.yml` exist
6. `update_ansible_galaxy` - `ansible-galaxy install -r requirements.yml`, only if that file exists. It does (pins `community.general`, the source of every non-`ansible.builtin` module used across `roles/` - `osx_defaults`, `git_config`, `homebrew`, `homebrew_cask`, `homebrew_tap`), so this step actually runs - though it's largely redundant in practice, since `brew install ansible`/`apt-get install ansible` already installs the full `ansible` metapackage bundling `community.general`, not just `ansible-core`. It's explicit pinning/hygiene, not the only thing providing the collection.
7. `run_ansible` - `ansible-playbook playbooks/main.yml [--check] [-vv] [--tags TAGS] --ask-become-pass`

Flags: `-h/--help`, `--version` (note: parsed as `-i|--version`, not `-v`), `-d/--dry-run` (`--check`), `-v/--verbose` (`-vv`), `--skip-deps`, `--no-clone`, `-t/--tags TAGS`.

## `cleanup.sh` - uninstall

Parses `--all`/`--role ROLE`/`--tags TAGS` and runs
`ansible-playbook playbooks/cleanup.yml` with `-e _cleanup_mode=...`
(+ `_cleanup_role`/`_cleanup_tags`/`_skip_confirmation` as applicable).
`--list`/`--list-tags` are local-only (no ansible invocation) and read
directly from each role's `roles/<name>/meta/manifest.yml` (+
`roles/mise/meta/manifest.yml`'s `mise_managed_tools` list for tools with no
role directory of their own) - **not** from `group_vars/all.yml`. There is
no central role catalog anywhere in this repo; if you add a new field to a
`meta/manifest.yml` schema, `list_roles()`/`list_tags()` here are bash-side
duplicate readers of that same data and need updating too, same as
`pre_tasks/load_role_catalog.yml`'s ansible-side reader (shared by both
`playbooks/main.yml` and `playbooks/cleanup.yml`).

`install.sh -t/--tags` resolves against this exact same manifest catalog
(via `pre_tasks/load_role_catalog.yml`), not just Ansible's native
per-task tags - a tag matches if it's a role's own directory name OR any
tag in that role's `meta/manifest.yml` `tags:` list (e.g. `-t proton`
selects every role tagged `proton`, same set `cleanup.sh --tags proton`
would remove). Roles with no manifest (config-only roles, see
`meta/manifest.yml` note below) fall back to matching only their own name.

Flags: `-a/--all`, `-r/--role ROLE`, `-t/--tags TAG1,TAG2`, `-l/--list`,
`-L/--list-tags`, `-d/--dry-run`, `-y/--yes`, `-v/--verbose`, `-h/--help`.

## `check-brew-drift.sh` - find untracked Homebrew installs

No `ansible-playbook` invocation at all - pure bash, reads the same
`roles/<name>/meta/manifest.yml` manifests `cleanup.sh --list` does, plus
`roles/mise/meta/manifest.yml`'s `mise_managed_tools` list (same file that
now renders `~/.config/mise/config.toml` via
`roles/mise/templates/config.toml.j2` - there's no static
`roles/mise/files/config.toml`). Diffs `brew leaves`
(deliberately not `brew list --formula` - leaves excludes transitive
dependencies like `openssl`/`readline` that would otherwise flood the
output) and `brew list --cask -1` against every `brew_package`/`brew_cask`/
`brew_tap` value found across those manifests, including both the
single-line (`brew_cask: "x"`) and list (`brew_cask:\n  - "x"`) forms - see
`roles/fonts/meta/manifest.yml` for the list form, it's the only one that
uses it today. Formulae that match a mise-managed tool name get flagged
distinctly ("already mise-managed, consider `brew uninstall`") instead of
just "untracked", per `AGENTS.md`'s Homebrew/mise PATH-ownership rule.

Exit codes are meaningful and intended to be scripted against: `0` nothing
untracked, `1` untracked things found, `2` error (e.g. no `brew` on PATH).
No `--yes`/mutating flags - this only ever reads state, never
installs/uninstalls anything itself.

Bash 3.2 constraint applies here too, more so than the other two scripts:
no associative arrays (bash 4+ only) and no `mapfile`/`readarray`, since
those aren't available in macOS's stock `/bin/bash`. Set membership (`is
this formula tracked?`) is done via temp files + `grep -vxFf` instead of a
hash map. Uses `find -print0`/`xargs -0` throughout, not plain `find |
xargs`, since this repo's own directory path can contain spaces.

Run it manually: `./bin/check-brew-drift.sh`.

## Key Functions (shared patterns between install.sh/cleanup.sh)

- `detect_os` / `command_exists` (`install.sh` only)
- `ubuntu_setup`/`arch_setup`/`fedora_setup`/`macos_setup` (`install.sh` only) - OS-specific prerequisite installation
- `__task` / `_task_done` / `_stop_spinner` / `_spinner` (`install.sh` only) - spinner lifecycle
- `_cmd` (`install.sh` only) - runs a command, hides output, logs to `~/.dotfiles.log`, prints the log and exits 1 on failure
- `show_help` / `show_version` (`install.sh`), `usage` (`cleanup.sh`)

## Visual Feedback

Catppuccin **Macchiato** palette via ANSI truecolor escapes,
duplicated verbatim in all three scripts (no shared color file - each
re-declares its own `CAT_*` variables). `install.sh`'s spinner uses a
sentinel-file approach, not `kill`/signals - explicitly to work around a
SIGTERM warning under macOS's bundled bash 3.2 (which `macos_setup` also
detects and offers to upgrade via `brew install bash`). Cursor visibility
via `tput civis`/`cnorm`. `check-brew-drift.sh` only uses the color escapes
for output - no spinner, no cursor control, no `tput` dependency.

## Gotchas

- `install.sh`/`cleanup.sh` require `tput` (ncurses) for the spinner/cursor control; `install.sh` exits immediately if it's missing. `check-brew-drift.sh` has no such dependency.
- `install.sh` creates `~/.dotfiles_run` on first successful (non-dry-run) completion, to suppress the "next steps" message on subsequent runs.
- `install.sh` logs to `~/.dotfiles.log`; command output is otherwise hidden and only shown on failure.
- Neither script has per-role `uninstall.sh` scripts or an `export -f`-based mechanism for them - that's a different project's (TechDufus) architecture, not this one's. Uninstall here is entirely ansible-driven via `roles/cleanup` + each role's `meta/manifest.yml`, invoked through `playbooks/cleanup.yml`.
- Both scripts derive `PROJECT_DIR` as `$(dirname "${BASH_SOURCE[0]}")/..` and `pushd` into it (or the cloned `$DOTFILES_DIR`) before invoking `ansible-playbook`, so `ansible.cfg`'s `inventory = hosts` resolves relative to the repo root regardless of where the script was invoked from. This is why both scripts tolerate living in `bin/` one level below the repo root - moving them further (e.g. `bin/sub/`) would break that assumption.