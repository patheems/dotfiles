# Quick Start

Get from a fresh machine to a fully-configured one.

## 1. Prerequisites

- macOS or Ubuntu (`bin/install.sh` also has Fedora/Arch bootstrap code, but
  those aren't actively exercised yet). Roles dispatch by
  `ansible_facts['distribution']` - see `docs/ROLES.md` - so a role only
  works on a given OS once its `MacOSX.yml`/`Ubuntu.yml` task file exists.
- A stable internet connection (Homebrew/apt, mise, and role installers all
  fetch over the network).

`bin/install.sh` bootstraps everything else (git, Python, Ansible via the
OS's package manager) - you don't need to install those yourself first.

## 2. Get the repo onto the machine

```bash
git clone <this-repo-url> ~/.dotfiles
cd ~/.dotfiles
```

If you're already inside a working copy elsewhere, you can also run
`./bin/install.sh --no-clone` to install from the current checkout instead of
cloning to `~/.dotfiles`.

## 3. Run the installer

```bash
./bin/install.sh                        # full install
./bin/install.sh --dry-run               # preview only, no changes
./bin/install.sh --tags git,mise,docker  # only specific roles
./bin/install.sh --skip-deps             # skip the git/python/ansible bootstrap
```

You'll be prompted for your sudo password (`--ask-become-pass`) partway
through - some roles need it for privileged installs.

## 4. Set up secrets (Proton Pass)

Nothing sensitive lives in this repo - `group_vars/all.yml`'s `pp:` block
only holds `pass://<vault>/<item>/<field>` references, resolved at
ansible-run time via the Proton Pass CLI (`pass-cli`). `./bin/install.sh`
prompts to install it (via Homebrew) during step 3 above and triggers
`pass-cli login` right after - accept both prompts so you don't need to run
the installer twice just to pick up secrets.

One-time, per machine (only needed if you skipped the prompt above, or
`pass-cli` was already installed before it existed):

```bash
pass-cli login   # interactive; the session persists after this
```

Then create the vault items referenced in the comments above `pp:` in
`group_vars/all.yml` (git email, SSH signing key, allowed-signers note,
lock-screen contact). Re-run the playbook afterward - `roles/git`,
`roles/ssh`, and `roles/system` all fail soft with a warning if Proton Pass
isn't installed/authenticated yet, so nothing breaks if you run the installer
before doing this step.

```bash
./bin/install.sh --tags git,ssh,system   # picks up the new secrets
```

## 5. You're done

Re-running `./bin/install.sh` any time is safe - Ansible is idempotent, so it
only changes what's actually out of sync. See the root `README.md` for
per-machine settings and multi-identity git config, or `docs/ROLES.md` if
you want to add something new.