# Configuration Reference

Everything configurable lives in `group_vars/`. There is no separate
`config.yml`/profile system - you edit YAML variable files directly.

- `group_vars/all.yml` - shared across every machine this repo runs on.
- `group_vars/<hostname>.yml` (e.g. `mac_mini.yml`, `macbook_pro.yml`) -
  values that should differ per machine. Loaded via
  `pre_tasks/detect_host_profile.yml`, which detects the current machine by
  hardware model (`system_profiler`) and `include_vars`s the matching file -
  see "Per-Machine Settings" in the root `README.md` for why this exists
  instead of relying on Ansible's normal inventory-group `group_vars`.

## `group_vars/all.yml`

### Paths

`backup_dir`, `config_dir`, `data_dir`, `dotfiles_dir` - standard XDG-ish
locations, derived from `$HOME` / `inventory_dir`. Rarely need editing.

### Work environment variables

`work_azure_subscription_id` (from `$WORK_AZURE_SUB`), `work_aws_profile`,
`work_kubeconfig` - consumed by `roles/zsh`'s directory-based
auto-profile switching (`roles/zsh/files/zsh/auto-profile.zsh`).

### Secrets (`pp:` block)

Proton Pass references only - `pass://<vault>/<item>/<field>`, resolved at
run time via `pass-cli`. Never put a real secret value here. Current keys:

- `pp.git.user.email` - personal git email
- `pp.git.allowed_signers` - the "SSH - GitHub Allowed Signers" note
- `pp.git.work.user.email` / `pp.git.work.signing_key_ref` (optional) - work
  identity
- `pp.ssh.<service>.<group>` - list of `{name, vault_path}` SSH keys to
  deploy, one entry per key; `<service>` can be any name (`github`,
  `digitalocean`, `aws`, `azure`, ...) and `<group>` lets you split a
  service's keys further (`personal`, `work`, ...) - `roles/ssh` flattens
  all of them automatically, no code change needed to add a new service
- `pp.system.contact_phone` - lock-screen contact note
- `pp.system.profile_picture` - `{vault_name, item_title}` of a note item with
  the user profile picture attached (attachments aren't addressable by a
  `pass://` field URI)

See the one-time setup steps in `docs/QUICKSTART.md` and the vault-item
naming convention documented in the comments directly above `pp:` in the
file itself (that's the source of truth if this doc ever drifts).

### Git identity

- `git_user_name`, `git_user_email` (fallback - overridden at runtime by
  `pp.git.user.email` once `pass-cli login` has run; keep the checked-in
  value a non-identifying placeholder)
- `git_editor`, `git_enable_signing` + `git_signing_key`,
  `git_use_commit_template`, `git_use_global_gitignore`
- `git_work_github_owner` (optional) - GitHub account whose HTTPS URLs get
  rewritten to SSH in the work gitconfig

### Multiple git identities (`git_configure_work`, `git_clients`)

`roles/git` can switch git identity (and optionally SSH signing key)
automatically by directory:

```yaml
git_configure_work: true
git_work_directories:
  - "~/Projects/Work/"
  - "~/Projects/Clients/"

# EXAMPLES
git_clients:
  - slug: acme
    directory: "~/Projects/Clients/acme/"
    email_ref: "pass://Dotfiles/GitHub Acme/email"
    signing_key_ref: "pass://Dotfiles/SSH - GitHub Acme"   # optional, dedicated key
  - slug: globex
    directory: "~/Projects/Clients/globex/"
    email_ref: "pass://Dotfiles/GitHub Globex/email"
    # signing_key_ref omitted -> signs with the default id_ed25519_github key
```

Each `git_clients` entry needs its own Proton Pass item(s) - nothing else
needs to change. `signing_key_ref` is optional per entry; omit it to sign
with the default key already deployed by `roles/ssh`. **Whichever key signs
a commit, its public key needs its own line in the "SSH - GitHub Allowed
Signers" Proton Pass note** (`pp.git.allowed_signers`) - otherwise the
commit signs successfully but fails local verification
(`git log --show-signature`). This is called out in `AGENTS.md` because it's
easy to miss.

Matching shell env vars (`AWS_PROFILE`, `KUBECONFIG`, etc.) are derived by
convention from the same `<slug>` in `roles/zsh/files/zsh/auto-profile.zsh`
- no separate list to keep in sync.

If you don't need per-client identities, leave `git_clients: []` and set
`git_configure_work: false`.

### macOS system defaults (`roles/system`)

`macos_screenshot_dir`, `macos_contact_phone` (fallback, overridden at
runtime by `pp.system.contact_phone`), `macos_lockscreen_contact_enabled`
(default `true` - `LoginwindowText` is a machine-wide macOS setting with no
per-user equivalent, so set this to `false` in a host's
`group_vars/<name>.yml` if that Mac has more than one real user account).
Per-host identity (`macos_computer_name`, `macos_host_name`,
`macos_local_host_name`) lives in the gitignored local override files (see
below). Dock sizing (`macos_dock_autohide`,
`macos_dock_size`, `macos_dock_orientation`), input tuning
(`macos_mouse_scaling`, `macos_trackpad_scaling`), `macos_is_laptop`
(gates the battery-only display-dim task), and `macos_fast_user_switching`
(default `false`) live in the per-machine files
instead - see below. All of these have defaults inline
in their respective `roles/system/tasks/defaults/*.yml` file (dock.yml,
inputs.yml, battery.yml, ...), so a machine with no
`group_vars/<hostname>.yml` override still gets sane values.

Wallpaper schedule: `macos_wallpaper_set` (a folder name under
`roles/system/files/wallpaper/<name>/{day,night}/`; empty skips the
feature), `macos_wallpaper_day_time`, `macos_wallpaper_night_time`.
Wallpaper folders are gitignored, since the images are usually someone
else's copyrighted work: copy a set into place locally before running
the play. If the folder is missing, the wallpaper tasks are skipped.

### Update reminder (`roles/update_reminder`)

`update_reminder_enabled`, `update_reminder_interval_days` - a periodic
reminder (launchd dialog on macOS, systemd user timer on Ubuntu) to run the
`update`/`mup` aliases. Override per host to disable or change the cadence.

### WezTerm workspaces (`roles/wezterm`)

`macos_wezterm_personal_path`, `macos_wezterm_work_path`,
`macos_wezterm_clients_path` - project directories for the personal/work/
clients workspaces. The first two default to `~/Projects/{Personal,Work}`
and are created automatically; per-host overrides are not auto-created. The
clients workspace only appears once its directory exists and has at least
one client folder.

### Role metadata (install tags + cleanup)

Not configured here. Lives in `roles/<name>/meta/manifest.yml`, one file per
role - drives both `install.sh -t/--tags` category matching and
`cleanup.sh` - see `docs/ROLES.md`.

## `group_vars/<hostname>.yml`

Example (`group_vars/mac_mini.yml`):

```yaml
macos_dock_autohide: true
macos_dock_size: 32
macos_dock_orientation: "right"
macos_mouse_scaling: 3.5
# No battery - roles/system's Battery block (display-dim-on-battery) is skipped.
macos_is_laptop: false
macos_fast_user_switching: true
```

Add a new file per additional machine, matched by whatever
`pre_tasks/detect_host_profile.yml` keys off (hardware model by default -
swap in hostname or an env var if that's more reliable for your fleet).

## Local overrides (`group_vars/*.local.yml`)

For values you don't want in the repo, such as hostnames, put them in a
gitignored local file. `pre_tasks/detect_host_profile.yml` loads these last,
so they override everything else, in this order:

1. `group_vars/all.local.yml` - every machine
2. `group_vars/<profile>.local.yml` - one machine (`mac_mini`, `macbook_pro`)

Missing files are skipped. Start from `group_vars/example.local.yml.example`.
Local files only exist on the machine that has them, so recreate them before
the first run on a freshly installed Mac; otherwise those settings are skipped
for that run.

## What's not configurable via `group_vars`

- **Which roles run** - there's no role toggle list. `playbooks/main.yml`
  runs every **non-underscore-prefixed** directory under `roles/`
  unconditionally. To disable a role, prefix its directory with `_`
  (see `docs/role-template/` for a ready-made skeleton, and `docs/ROLES.md`
  for the convention) or remove it.
- **mise-managed tool versions** - edit `roles/mise/meta/manifest.yml`'s
  `mise_managed_tools` list (each entry's `mise_version`), not a
  `group_vars` variable. That file is the single source of truth for the
  tool list - it drives both `bin/cleanup.sh` eligibility and the rendered
  `~/.config/mise/config.toml` (`roles/mise/templates/config.toml.j2`).
- **Per-role dotfiles/configs** (shell aliases, app settings, etc.) - these
  live as static files or templates under each `roles/<name>/files/` or
  `templates/`, not as YAML variables.

## Testing changes

```bash
./bin/install.sh --dry-run --tags git   # preview, one role
./bin/install.sh --tags git --verbose   # apply, verbose ansible output
```