# Cleaning up installed roles

`bin/cleanup.sh` drives `playbooks/cleanup.yml`, which uninstalls whatever
was installed by the roles - reading uninstall metadata straight from each
role's own `roles/<name>/meta/manifest.yml` (see "Role metadata" in
`docs/ROLES.md`). There is no central role catalog to keep in sync. The
same manifest also drives `install.sh -t/--tags` category matching - see
`docs/CONFIGURATION.md`.

## Basic operations

```bash
# List every cleanup-eligible role/tool
./bin/cleanup.sh --list

# Output:
# === Available Roles ===
#
# Enabled Roles:
#   discord [gui-communication] - Voice and text chat for gaming and communities
#   drawio [gui-productivity] - Diagramming and flowchart application
#   docker-desktop [gui-dev] - Container development environment
#   ...
#
# Disabled Roles (underscore-prefixed):
#   (none currently - see "Adding a New Role" in the root README.md for the
#    underscore-prefix convention used to disable a role without deleting it)

# List every available tag
./bin/cleanup.sh --list-tags

# Output:
# === Available Tags ===
# gui (43 roles)
# dev (18 roles)
# cli (14 roles)
# cloud (13 roles)
# terraform (6 roles)
# security (5 roles)
# containers (5 roles)
# web (4 roles)
#   ...
```

`--list`/`--list-tags` are local-only - no Ansible invocation, no sudo
needed. Roles with `cleanup_enabled: false` in their manifest (e.g.
`roles/git`, `roles/mise` - protecting things a broad sweep should never
remove) still show up in `--list` but are skipped by `--all`.

## Cleanup a single role

```bash
# Preview what would be cleaned for a role/tool
./bin/cleanup.sh --role docker-desktop --dry-run

# Actually clean up a role/tool
./bin/cleanup.sh --role docker-desktop

# Skip the confirmation prompt (useful for scripting)
./bin/cleanup.sh --role docker-desktop --yes
```

## Cleanup by tags

```bash
./bin/cleanup.sh --tags gui              # all GUI applications
./bin/cleanup.sh --tags browser          # only browsers
./bin/cleanup.sh --tags gui,browser      # GUI and browsers specifically
./bin/cleanup.sh --tags cloud
./bin/cleanup.sh --tags dev
./bin/cleanup.sh --tags fonts
```

## Cleanup everything

```bash
./bin/cleanup.sh --all --dry-run   # preview everything cleanup_enabled
./bin/cleanup.sh --all             # clean up everything (confirms first)
./bin/cleanup.sh --all --yes       # no confirmation
./bin/cleanup.sh --all --verbose
```

`--all` only touches roles whose manifest sets `cleanup_enabled: true` -
`git`, `mise`, and anything else explicitly guarded is skipped even under
`--all`, per `AGENTS.md`'s "uninstall flows must not remove critical system
dependencies" rule.

## Advanced usage

```bash
./bin/cleanup.sh --tags gui --dry-run --verbose
./bin/cleanup.sh --all --yes --verbose            # unattended, e.g. CI
./bin/cleanup.sh --tags gui,productivity
./bin/cleanup.sh --tags gui,dev
```

All flags: `-a/--all`, `-r/--role ROLE`, `-t/--tags TAG1,TAG2`, `-l/--list`,
`-L/--list-tags`, `-d/--dry-run`, `-y/--yes`, `-v/--verbose`, `-h/--help`.

## Finding what's *not* tracked (the reverse problem)

`bin/cleanup.sh` only ever acts on roles it already knows about. It has no
way to tell you about a package you `brew install`ed by hand outside any
role - that's what `bin/check-brew-drift.sh` is for:

```bash
./bin/check-brew-drift.sh
```

It diffs what's actually installed via Homebrew (`brew leaves` for
formulae - so transitive dependencies don't drown out the report - and
`brew list --cask`) against every `brew_package`/`brew_cask`/`brew_tap`
declared across `roles/*/meta/manifest.yml`, the same manifests `--list`
above reads. Anything installed but not declared anywhere gets printed,
with one extra distinction: a formula that duplicates a tool already
managed by `roles/mise/meta/manifest.yml`'s `mise_managed_tools` list is called out separately
("already mise-managed - consider `brew uninstall` instead of a role"),
since that's the exact Homebrew/mise PATH conflict `AGENTS.md` warns
against, not just an ordinary gap.

It's read-only - no `--yes` flag, nothing gets installed or removed for
you. Exit codes are meant to be scripted against: `0` nothing untracked,
`1` untracked things found, `2` error. For anything worth keeping
permanently, follow "Adding a New Role" in the root `README.md` /
`docs/ROLES.md`; for one-off installs you don't need anymore, plain
`brew uninstall`/`brew untap` is enough - no role required either way.