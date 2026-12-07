# Troubleshooting

## Bootstrap issues

### `Error: 'tput' is required but not found`

Both `bin/install.sh` and `bin/cleanup.sh` require `tput` (ncurses) for
spinner/cursor control and exit immediately without it.

- Ubuntu/Debian: `apt install ncurses-bin`
- Arch: `pacman -S ncurses`
- macOS: ships with the system by default; if missing, something unusual is
  going on with your shell environment.

### "Missing directory" from `verify_structure`

`bin/install.sh` checks that `roles/`, `playbooks/`, `group_vars/`, `bin/`,
`ansible.cfg`, `hosts`, `group_vars/all.yml`, and `playbooks/main.yml` all
exist before proceeding. If you see this, you likely have a partial clone or
ran the script from somewhere it can't find the rest of the repo - `bin/`
scripts derive their own project root as `$(dirname "$0")/..`, so as long as
`bin/install.sh` itself is intact relative to the repo root, this should
self-resolve.

### macOS: warning about bash 3.2 / SIGTERM

`macos_setup` in `bin/install.sh` detects macOS's ancient bundled bash (3.2)
and offers to `brew install bash`. The spinner is already written to avoid
`kill`/signals specifically to route around a SIGTERM warning on that bash
version, so this is informational, not a hard failure - you can decline and
continue.

## Proton Pass issues

### Roles warn "Proton Pass isn't installed/authenticated" but continue

This is intentional, not a bug - `roles/git`, `roles/ssh`, and `roles/system`
are designed to fail soft (`AGENTS.md`) rather than break the whole run when
secrets aren't available yet. Fix it by:

```bash
pass-cli login
```

Then re-run the playbook (or just the affected roles):

```bash
./bin/install.sh --tags git,ssh,system
```

### `pass-cli: command not found`

`bin/install.sh`'s `macos_setup` prompts to install it (`brew install
proton-pass-cli`) as part of a normal `./bin/install.sh` run - if you
declined the prompt, or ran with `--skip-deps`, just rerun `./bin/install.sh`
and accept it (or install it yourself with `brew install proton-pass-cli`).

### Commits sign successfully but fail local verification

`git log --show-signature` failing on a commit that otherwise signed fine
almost always means the signing key's public key is missing a matching line
in the **"SSH - GitHub Allowed Signers"** Proton Pass note
(`pp.git.allowed_signers` in `group_vars/all.yml`). Every key that may sign
a commit - the default key, a work key, any per-client `git_clients[].
signing_key_ref` - needs its own line in that note. See "Multiple Git
Identities" in `docs/CONFIGURATION.md`.

## Sudo / permission issues

### "Sudo is available, but no cached sudo credentials..." warning (Linux)

`pre_tasks/detect_sudo.yml` couldn't confirm passwordless or cached sudo, so
`can_install_packages` may end up `false` and privileged (`apt`) installs
will be skipped with a warning rather than prompt mid-run. Either:

```bash
sudo -v                              # pre-cache credentials, then re-run
./bin/install.sh --ask-become-pass   # or let ansible prompt (this is on by default already)
```

macOS is unaffected for almost every role - Homebrew installs don't need
sudo, so `can_install_packages` is unconditionally true there. The one
exception is pkg-based casks - see below.

### macOS: a cask install fails with "sudo: a password is required"

A handful of casks (`roles/microsoft-onedrive`, `roles/microsoft-teams`) ship as a
signed `.pkg`, not a plain `.app` bundle - Homebrew has to shell out to
`sudo /usr/sbin/installer` itself to run that installer. That nested `sudo`
call is spawned by the `brew` subprocess, not by Ansible, so it's entirely
separate from `--ask-become-pass`/`become:` - Ansible's own become password
is never exposed as a template variable at all (confirmed empirically:
`{{ ansible_become_password }}` is `Undefined` even right after typing a
real password at that prompt), so there's no way to reuse it here.

Each pkg-based cask role includes `pre_tasks/require_pkg_cask_sudo_password.yml`
right before its `homebrew_cask` task, which prompts once per run for a
masked sudo password and passes it via `sudo_password:` -
`community.general.homebrew_cask` uses that to set up a `SUDO_ASKPASS`
helper so the nested `sudo installer` call can authenticate without a TTY.
Answering that prompt is all that's needed; leaving it blank skips that
one cask with a clear message instead of the raw
`sudo: a password is required` error, and the role's `block`/`rescue`
still fails soft either way so nothing else in the run breaks. If a second
pkg-based cask role runs in the same invocation, it reuses the answer
instead of prompting again.

Deliberately not automated further than a one-time-per-run prompt (e.g.
via a scoped NOPASSWD sudoers rule for `/usr/sbin/installer`, or storing
the password in Proton Pass) - a NOPASSWD rule permanently loosens sudo
for that binary system-wide, and pkg-based cask installs were judged not
worth making dependent on `pass-cli`/Proton Pass being set up and
authenticated.

### "No privilege escalation method detected" warning

No usable sudo at all was found for a Linux install. Package installation
and system-level roles will be skipped; GUI-app roles installed via mise or
user-level mechanisms should still work.

## Configuration issues

### A role fails with an undefined variable

Check `group_vars/all.yml` and the relevant per-machine
`group_vars/<hostname>.yml` first - most role variables have sane defaults,
but a few (like `git_user_email`, `macos_contact_phone`) are intentionally
non-identifying `<CHANGE>` placeholders meant to be overridden by resolved
`pp:` values once Proton Pass is authenticated, not edited in place.

### `ansible-galaxy install` step seems to do nothing

`update_ansible_galaxy` in `bin/install.sh` runs
`ansible-galaxy install -r requirements.yml`, which pins `community.general`
(used by `osx_defaults`, `git_config`, `homebrew`, `homebrew_cask`,
`homebrew_tap`, `homebrew_services` across `roles/` - see `docs/ROLES.md`).
It usually looks like a no-op because Homebrew's `ansible` package (and most
distro packages) already bundle `community.general` via the full `ansible`
metapackage, not just `ansible-core`, so the collection is typically already
present and the install step has nothing new to fetch.

## Getting help

```bash
./bin/install.sh --dry-run --verbose --tags <role>   # isolate one role, see full output
cat ~/.dotfiles.log                                   # last failed command's output
```

`bin/install.sh` hides command output by default and only surfaces it (from
`~/.dotfiles.log`) on failure - re-run with `--verbose` first if a failure
message alone isn't enough to diagnose.

## Recovery

There's no single "reset everything" command - uninstall is per-role via
`bin/cleanup.sh` (see `docs/CLEANUP.md`). To disable a problematic role
going forward without deleting it, prefix its directory with `_`
(`mv roles/<name> roles/_<name>`) - `playbooks/main.yml` skips
underscore-prefixed directories.
