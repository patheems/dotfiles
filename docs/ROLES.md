# Role Development Guide

Roles need no registration anywhere: `playbooks/main.yml` runs every
non-underscore-prefixed directory under `roles/` unconditionally.

## Quick start

1. **Check mise first.** Before writing a Homebrew-based role for a CLI
   tool, check `roles/mise/meta/manifest.yml`'s `mise_managed_tools` list
   and https://mise-versions.jdx.dev/ - if mise already manages the tool (or
   could), add it there instead of creating a role. A Homebrew role and mise
   both trying to own the same binary fight over `PATH` ownership. This is a
   hard rule in `AGENTS.md`, not just a suggestion.
2. Copy `docs/role-template/` to `roles/<name>/` (see "Starting from the
   template" below) rather than writing `tasks/main.yml` from scratch.
3. That's it for install - it runs automatically next time
   `./bin/install.sh` runs.
4. If it installs something via Homebrew, fill in
   `roles/<name>/meta/manifest.yml` so `./bin/cleanup.sh` can uninstall it
   later, and so `./bin/install.sh -t/--tags` can select it by category (see
   "Role metadata" below). If mise manages it instead, add the tool name to
   `roles/mise/meta/manifest.yml`'s `mise_managed_tools` list instead and
   delete the role-level manifest.

## Starting from the template

`docs/role-template/` is a ready-to-copy role skeleton:

```text
docs/role-template/
├── tasks/
│   ├── main.yml      # OS-dispatch pattern, already wired up - usually needs no edits
│   ├── MacOSX.yml     # cask install via role_config.brew_cask - already wired up
│   └── Ubuntu.yml     # empty - fill in an apt/sudo-fallback install block, or delete
│                         if the role is macOS-only
├── files/             # empty - static files to deploy, if any
├── handlers/          # empty - Ansible handlers, if any
└── meta/
    └── manifest.yml   # empty description/category/tags/brew_cask fields
```

```bash
cp -r docs/role-template roles/<name>
```

Fill in `meta/manifest.yml`'s fields - `tasks/MacOSX.yml` already
references `role_config.brew_cask`, so a GUI app cask needs no task-file
edit at all, just `brew_cask: "..."` in the manifest. For a CLI formula
instead, swap `tasks/MacOSX.yml`'s `community.general.homebrew_cask` for
`community.general.homebrew` and `role_config.brew_cask` for
`role_config.brew_package` (and use `brew_package:` in the manifest, not
`brew_cask:`). Fill in `tasks/Ubuntu.yml` if the role should also run on
Ubuntu (referencing `role_config.apt_package` the same way - see
"Referencing the package name" below - or delete the file if the role is
macOS-only; `tasks/main.yml`'s dispatch just skips distributions with no
matching task file). Delete `files/`/`handlers/` if unused.

## Key patterns

### OS dispatch (used by nearly every role)

```yaml
- name: "{{ role_name }} | Checking for Distribution Config: {{ ansible_facts['distribution'] }}"
  ansible.builtin.stat:
    path: "{{ role_path }}/tasks/{{ ansible_facts['distribution'] }}.yml"
  register: distribution_config

- name: "{{ role_name }} | Run Tasks: {{ ansible_facts['distribution'] }}"
  ansible.builtin.include_tasks: "{{ ansible_facts['distribution'] }}.yml"
  when: distribution_config.stat.exists
```

`ansible_facts['distribution']` is `MacOSX`, `Ubuntu`, `Debian`, etc. Only
create the distribution files you actually support - the `stat` check makes
missing ones a silent no-op rather than a failure. Wrap the include in a
`block`/`rescue` (see `roles/mos/tasks/main.yml`) if a distribution-specific
failure shouldn't abort the whole run:

```yaml
block:
  - ansible.builtin.include_tasks: "{{ ansible_facts['distribution'] }}.yml"
rescue:
  - ansible.builtin.debug:
      msg: "⚠️  {{ role_name }} running distribution tasks encountered errors"
when: distribution_config.stat.exists
```

### Referencing the package name (`role_config`)

`playbooks/main.yml`'s `include_role` loop passes every role's own
`meta/manifest.yml` in as `role_config` (`{}` if the role has none) - the
exact same variable name/shape `playbooks/cleanup.yml` already passes into
`roles/cleanup`. Reference the package name from there instead of hardcoding
it a second time in `tasks/MacOSX.yml`/`tasks/Ubuntu.yml`:

```yaml
# tasks/MacOSX.yml
- community.general.homebrew_cask:
    name: "{{ role_config.brew_cask }}"
    state: present

# tasks/Ubuntu.yml
- ansible.builtin.apt:
    name: "{{ role_config.apt_package }}"
    state: present
```

One name, one place (`meta/manifest.yml`) - install and `bin/cleanup.sh`
can't drift apart. Only do this for a straight package-name install; roles
whose Ubuntu path adds a repo/key first or installs a differently-named
package than the macOS cask (see `roles/google-chrome`, `roles/brave`) still
wire the repo setup by hand, they just reference `role_config.apt_package`
for the final install task's package name instead of hardcoding that too.
Skip it entirely for roles with no plain package name (multi-formula roles
like `roles/git`, or a `.deb`/script-based install like `roles/discord`/
`roles/mise`'s Ubuntu path).

### Sudo fallback (Linux roles that need `apt`)

`pre_tasks/detect_sudo.yml` runs before every role and sets
`can_install_packages` (true on macOS via Homebrew, or on Linux only if
passwordless/cached/become-provided sudo is actually available). Gate
privileged installs on it and provide a soft failure path otherwise
(pattern from `roles/git/tasks/Ubuntu.yml`):

```yaml
- ansible.builtin.apt:
    name: [git]
    state: present
  become: true
  when:
    - can_install_packages | default(false)
    - git_check.rc != 0

- when:
    - not (can_install_packages | default(false))
    - git_check.rc != 0
  block:
    - ansible.builtin.debug:
        msg: "⚠️  Git is not installed and sudo is not available..."
```

macOS roles generally don't need this - Homebrew installs don't require
sudo, so `can_install_packages` is unconditionally true there.

### Optional integrations (Proton Pass, etc.)

`pre_tasks/detect_protonpass.yml` sets `pp_installed` / `pp_authenticated`
before every role. Roles that consume `pp:` secrets (`roles/git`,
`roles/ssh`, `roles/system`) must fail soft with a warning if Proton Pass
isn't ready yet, not break the whole play - this is a hard rule in
`AGENTS.md`. Same principle applies to any other optional host/integration
dependency.

### Config deployment

Static files: `roles/<name>/files/`, copied with
`ansible.builtin.copy`. Files needing variable substitution:
`roles/<name>/templates/`, deployed with `ansible.builtin.template`
(`.j2` extension). See `roles/git/templates/` for an example of the latter.

### Secrets

Never read secrets directly - reference them via `pp:` in
`group_vars/all.yml` (`pass://<vault>/<item>/<field>`) and resolve with
`pass-cli` at task time. Any task that touches a resolved secret value must
set `no_log: true` (`AGENTS.md`).

## Role metadata (`roles/<name>/meta/manifest.yml`)

Named `manifest.yml`, not `cleanup.yml` - it's general role metadata, not
just cleanup data: `category`/`tags` also drive `install.sh -t/--tags`
category selection (e.g. `-t proton` matches every role tagged `proton`),
so `cleanup_enabled` is the only field in here that's actually
cleanup-specific.

There is no central role catalog - `bin/cleanup.sh --list`/`--list-tags`
and `pre_tasks/load_role_catalog.yml` (shared by `playbooks/main.yml` and
`playbooks/cleanup.yml`) all read every role's own manifest directly at
runtime, so install logic and its metadata can't drift apart. Schema:

```yaml
description: "Distributed version control system"
category: "core"
tags: [git, vcs, core]
cleanup_enabled: false   # set false to protect something critical
brew_package: "git"      # or brew_cask (+ brew_tap if needed)
apt_package: "git"       # optional - Ubuntu package name, if the role has one
```

- `apt_package` is what `roles/cleanup/tasks/Ubuntu.yml` uninstalls via
  `apt` on Linux, the same way `brew_cask`/`brew_package` drive macOS
  cleanup - a role with a plain `apt` install and no `apt_package` in its
  manifest is installed on Ubuntu but silently *not* cleanup-eligible there.
  Reference it (and `brew_cask`/`brew_package`) from `tasks/MacOSX.yml`/
  `tasks/Ubuntu.yml` via `role_config` instead of hardcoding the name a
  second time - see "Referencing the package name" above.
- `cleanup_enabled: false` on anything that would break the system if
  removed by a broad `--all`/`--tags` sweep - e.g. `roles/git`'s manifest is
  guarded because **uninstall flows must not remove `git`, `ansible`, or
  system `python`** (`AGENTS.md`). `roles/mise`'s manifest is guarded too,
  since removing mise breaks shim/PATH management for every mise-managed
  tool at once. A role missing `cleanup_enabled` entirely defaults to
  `false` (backfilled by `pre_tasks/load_role_catalog.yml`) - it still
  shows up in `--list` and still matches `install.sh -t/--tags` by category,
  it's just never touched by `cleanup.sh --all`/`--tags`.
- Roles with no `meta/manifest.yml` at all simply aren't cleanup-eligible
  (`system`, `zsh`, `cleanup`, `mc`, `claude_code`, etc.) - usually because there's
  nothing meaningful to uninstall, or a generic sweep shouldn't touch them.
  `install.sh -t/--tags` still works for these, falling back to matching
  just the role's own directory name.
- `manages_service: true` marks a role that installs a background daemon
  (a `brew services`-managed launchd job on macOS, a systemd
  `<apt_package>@<user>.service` instance on Ubuntu) rather than a plain
  binary - `roles/cleanup/tasks/{MacOSX,Ubuntu}.yml` stop/disable the
  service before uninstalling the package. See `roles/syncthing` for the
  reference implementation.
- mise-managed tools get their metadata from `roles/mise/meta/manifest.yml`'s
  `mise_managed_tools` list instead of an individual manifest. Most have no
  `roles/<name>/` directory at all; the few that need config deployed
  (`starship`, `eza`, `herdr`) have a config-only role with no manifest -
  mise installs the binary, the role only writes its config.

If you add a new field to this schema, remember there are **two**
independent readers to update: `bin/cleanup.sh`'s `list_roles()`/
`list_tags()` (bash-side) and `pre_tasks/load_role_catalog.yml`
(ansible-side, shared by both playbooks) - plus any role that reads its own
manifest for something beyond listing.

## Testing

```bash
ansible-playbook playbooks/main.yml --syntax-check
./bin/install.sh --dry-run --tags <name>
./bin/install.sh --tags <name> --verbose
```

## Best practices

- Prefer fixing confusing structure/docs/automation over adding a workaround
  - and prefer expanding this doc over growing `AGENTS.md` (which is meant
    to stay minimal - see its own first line).
- Keep secrets out of the repo entirely, even as defaults - use `<CHANGE>`-
  style non-identifying sentinels the way `git_user_email` and
  `macos_contact_phone` do in `group_vars/all.yml`.
- Match an existing role's shape before inventing a new one - `roles/mos`
  and `roles/git` are good minimal and full-featured references,
  respectively.
- Add `meta/manifest.yml` in the same change that adds the install task, not
  as a follow-up - it's easy to forget once the role works.