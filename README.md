# 🛠️ Dotfiles with Ansible

Ansible-driven machine provisioning for macOS and Ubuntu - installs apps,
configures system defaults, and bootstraps secrets (Proton Pass) and SSH/git
identity, with the traditional dotfiles (zsh, git, wezterm, starship, ...)
as one part of that, not the whole of it. Loosely based on
[TechDufus/dotfiles](https://github.com/TechDufus/dotfiles) - borrows
structural ideas (block/rescue everywhere, per-distribution task files) but
is a much smaller, from-scratch reimplementation, not a fork. Two notable
departures: secrets go through [Proton Pass](https://proton.me/pass) instead
of 1Password, and role uninstall metadata is co-located per-role instead of
a central catalog.

See `AGENTS.md` for repo-specific rules and gotchas, and `docs/` for deeper
reference material (quick start, configuration, adding roles, cleanup,
troubleshooting).

## 📑 Contents

- [📦 Notable Tools](#-notable-tools)
- [📁 Structure](#-structure)
- [🚀 Installation](#-installation)
- [🔐 Secrets (Proton Pass)](#-secrets-proton-pass)
- [👤 Multiple Git Identities](#-multiple-git-identities)
- [💻 Per-Machine Settings](#-per-machine-settings)
- [➕ Adding a New Role](#-adding-a-new-role)
- [🧼 Uninstalling](#-uninstalling)
- [📚 Further Reading](#-further-reading)
- [🙏 Credits](#-credits)

## 📦 Notable Tools

A curated slice of what `roles/` sets up - not exhaustive; run
`./bin/cleanup.sh --list` for the full inventory of every role.

- **Shell & terminal** - WezTerm, Starship prompt, Zsh + zinit plugins, eza/bat/ripgrep/fzf
- **Languages & runtimes** - managed centrally via [mise](https://mise.jdx.dev/) (Node.js, Python, .NET, and more - see `roles/mise/meta/manifest.yml`'s `mise_managed_tools` list)
- **Cloud & infra** - AWS CLI, Azure CLI/azd, DigitalOcean CLI, Docker Desktop + Docker/Podman CLIs, kubectl/k9s, Terraform (+ tflint/terragrunt/terrascan)
- **Dev tools** - GitHub CLI, lazygit, JetBrains Toolbox, Postman, Bruno, git-extras
- **Security & secrets** - [Proton Pass](https://proton.me/pass) (secrets management), Proton VPN, GnuPG, SSH key provisioning
- **Everyday apps** - Brave/Firefox/Chrome/Edge, Discord/Signal/Teams/Thunderbird, Raycast, HiddenBar, Bartender, BetterDisplay, Cyberduck/Mountain Duck

## 📁 Structure

```text
dotfiles/
├── ansible.cfg                  # inventory = hosts, roles_path = roles
├── hosts                        # just [local] localhost - see "Per-machine settings"
├── AGENTS.md                    # repo-specific landmines
├── bin/
│   ├── install.sh                # bootstrap + run playbooks/main.yml
│   ├── cleanup.sh                 # run playbooks/cleanup.yml
│   ├── check-brew-drift.sh        # list Homebrew installs no role manifest declares
│   └── CLAUDE.md                 # implementation notes on the scripts
├── docs/                        # quick start, configuration, roles, cleanup, troubleshooting
│   └── role-template/           # copy-paste starting point for a new role, see below
├── pre_tasks/                   # run before every role, in this order
│   ├── detect_host_profile.yml  #   load group_vars/mac_mini.yml or macbook_pro.yml
│   ├── detect_sudo.yml          #   sets can_install_packages
│   ├── trust_homebrew_taps.yml  #   trust known third-party Homebrew taps
│   ├── detect_protonpass.yml    #   sets pp_installed / pp_authenticated
│   ├── backup_existing_dotfiles.yml # back up files this run may overwrite
│   └── load_role_catalog.yml    #   builds available_roles from every meta/manifest.yml
├── playbooks/
│   ├── main.yml                 # install: runs every roles/<name>/ directory, tag-filterable via each role's manifest.yml
│   └── cleanup.yml              # uninstall: driven by roles/<name>/meta/manifest.yml
├── group_vars/
│   ├── all.yml                  # global vars only - git identity, pp: refs, git_clients
│   ├── mac_mini.yml             # per-machine: dock size, ComputerName/HostName, WezTerm paths
│   └── macbook_pro.yml
└── roles/
    ├── <name>/
    │   ├── tasks/                # main.yml (+ optional MacOSX.yml / Ubuntu.yml)
    │   ├── files/ or templates/
    │   └── meta/manifest.yml     # optional - role metadata (description/category/tags/cleanup), see below
    └── mise/meta/manifest.yml    # also lists mise-managed tools (most have no role dir)
```

A role directory prefixed with `_` (e.g. `roles/_<name>/`) is skipped by
`playbooks/main.yml` - useful for disabling a role without deleting it.

Roles need no registration anywhere: `playbooks/main.yml` runs every
non-underscore-prefixed directory under `roles/` unconditionally.

## 🚀 Installation

```bash
./bin/install.sh                        # full install
./bin/install.sh --dry-run               # preview only
./bin/install.sh --tags git,mise,docker  # specific roles only
./bin/install.sh --skip-deps             # skip git/python/ansible bootstrap
./bin/install.sh --no-clone              # use local files, don't git pull
./bin/install.sh --verbose
./bin/install.sh --help
```

## 🔐 Secrets (Proton Pass)

Nothing sensitive lives in this repo. `group_vars/all.yml`'s `pp:` block only
holds `pass://<vault>/<item>/<field>` references, resolved at ansible-run
time via the Proton Pass CLI (`pass-cli`). `./bin/install.sh` offers to
install it (via Homebrew) partway through, the same way it offers to install
Homebrew itself, and triggers `pass-cli login` right after - accept both
prompts so a second run isn't needed just to pick up secrets.

One-time setup per machine:

1. Accept the Proton Pass CLI + login prompts in `./bin/install.sh` (or run
   `pass-cli login` yourself if you skipped them / it's already installed)
2. Create the vault items listed in the comments above `pp:` in
   `group_vars/all.yml` (git email, SSH signing key, allowed_signers note,
   lock-screen contact)

Re-running the playbook after login picks everything up automatically -
`roles/git`, `roles/ssh`, and `roles/system` all fail soft with a warning if
Proton Pass isn't installed/authenticated yet, rather than breaking the run.

## 👤 Multiple Git Identities

`roles/git` can switch git identity (and optionally SSH signing key)
automatically by directory - handy for freelance/consulting work where you
need a different email/key per client without manually swapping config.
Personal, a generic "work" identity, and per-client identities (via
`git_clients`) are all supported out of the box; the full schema and setup
steps are documented in the comments above `git_clients` in
`group_vars/all.yml`, and the matching shell-side directory convention
(`AWS_PROFILE`, `KUBECONFIG`, etc.) is in
`roles/zsh/files/zsh/auto-profile.zsh`. If you don't need this, leave
`git_clients` empty and set `git_configure_work: false`.

## 💻 Per-Machine Settings

If you run this across more than one machine, values that shouldn't be
identical everywhere (dock size, ComputerName, anything else machine-
specific) can live in their own `group_vars/<name>.yml` instead of `all.yml`.

Ansible's normal inventory-group `group_vars` auto-loading doesn't apply
here, since every play targets `hosts: localhost` /
`ansible_connection=local` - there's no distinct remote host for group
membership to key off. Instead, `pre_tasks/detect_host_profile.yml` detects
which machine it's on and `include_vars`s the matching file directly (this
repo's own copy does it by hardware model via `system_profiler`, since
`sysctl -n hw.model` returns an opaque, non-descriptive board ID on Apple
Silicon). Swap in whatever's reliable for distinguishing your own machines -
hostname, an environment variable, anything - and add a `group_vars/<name>.yml`
per machine.

## ➕ Adding a New Role

**Check mise first.** Before writing a Homebrew-based role for a CLI tool,
check `roles/mise/meta/manifest.yml`'s `mise_managed_tools` list and
https://mise-versions.jdx.dev/ - if mise already manages the tool (or
could), add it there instead of creating a role. A Homebrew role and mise
both trying to own the same binary fight over PATH ownership. This is a
hard rule in `AGENTS.md`, not just a suggestion.

1. Copy `docs/role-template/` to `roles/<name>/` - it already has the
   block/rescue + distribution-dispatch pattern wired up in `tasks/main.yml`,
   plus placeholder `tasks/MacOSX.yml`/`tasks/Ubuntu.yml` and
   `meta/manifest.yml` files to fill in.
2. That's it for install - it runs automatically next time, and `--tags`
   already resolves against whatever `category`/`tags` you fill in below.
3. If it installs something via Homebrew, add `roles/<name>/meta/manifest.yml`
   (`description`/`category`/`tags`/`cleanup_enabled` + `brew_package` or
   `brew_cask` [+ `brew_tap`]) so `bin/cleanup.sh` can uninstall it later.
   If mise manages it instead, add it to `roles/mise/meta/manifest.yml`'s
   `mise_managed_tools` list rather than a role-level manifest.

See `docs/ROLES.md` for the OS-dispatch/sudo-fallback/config-deployment
patterns in more depth.

## 🧼 Uninstalling

```bash
./bin/cleanup.sh --list                 # every cleanup-eligible role/tool
./bin/cleanup.sh --list-tags            # every tag
./bin/cleanup.sh --all                  # uninstall everything cleanup_enabled (confirms first)
./bin/cleanup.sh --role docker-desktop  # uninstall one role/tool by name
./bin/cleanup.sh --tags gui,browser
./bin/cleanup.sh --all --dry-run --verbose
```

Role metadata lives next to each role (`roles/<name>/meta/manifest.yml`),
not in a central catalog — both `playbooks/main.yml` (`--tags`, by category)
and `playbooks/cleanup.yml` (cleanup eligibility) build their lists
dynamically by reading every role's own manifest at runtime, so a role's
install logic and its metadata never drift apart. Roles with no manifest
simply aren't cleanup-eligible (`system`, `zsh`, `cleanup`, and config-only
roles like `starship`/`eza`/`herdr` whose binary mise installs — mostly
deliberate: either nothing to uninstall, or not something a generic sweep
should touch); `--tags` still falls back to matching their own
directory name for those.

See `docs/CLEANUP.md` for the full flag reference and example output.

## 📚 Further Reading

- [docs/QUICKSTART.md](docs/QUICKSTART.md) — fastest path from a fresh machine to a finished install
- [docs/CONFIGURATION.md](docs/CONFIGURATION.md) — full `group_vars/all.yml` reference
- [docs/ROLES.md](docs/ROLES.md) — role development guide
- [docs/CLEANUP.md](docs/CLEANUP.md) — `bin/cleanup.sh` usage reference
- [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) — fixes for common failures

## 🙏 Credits

- [TechDufus/dotfiles](https://github.com/TechDufus/dotfiles) — this repo's
  structural starting point (block/rescue everywhere, per-distribution task
  files); see the intro above for what diverges.
- The broader [dotfiles community](https://dotfiles.github.io) for the
  patterns and ideas this kind of setup borrows from in general, and
  [Daniel Kehoe](https://github.com/danielkehoe)'s
  [Mac setup guide](https://mac.install.guide/) specifically.
