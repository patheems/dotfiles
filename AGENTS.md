# AGENTS.md

This file is intentionally minimal. Add lines only for repo-specific landmines that are not obvious from the codebase.

- Secrets are referenced via Proton Pass `pass://...`; never add plaintext secrets to the repo.
- Setting a `signing_key_ref` — on a `git_clients` entry or on `pp.git.work.signing_key_ref` (group_vars/all.yml) — is not enough by itself: the matching Proton Pass item must exist, and that key's public key must also get its own line in the `SSH - GitHub Allowed Signers` note — otherwise commits made under that identity sign successfully but fail local verification (`git log --show-signature`).
- Optional host/integration work should fail soft instead of breaking the whole play, especially around sudo and Proton Pass.
- Secret-bearing tasks should use `no_log: true`.
- Uninstall flows must not remove critical system dependencies such as `git`, `ansible` or system `python`.
- Before adding a role for a CLI tool, check `roles/mise/meta/manifest.yml`'s `mise_managed_tools` list and https://mise-versions.jdx.dev/ — if mise already manages it (or can), don't create a competing Homebrew role; add it there instead (it drives the rendered `~/.config/mise/config.toml` too, via `roles/mise/templates/config.toml.j2`).
- Prefer fixing confusing structure, docs, or automation over growing this file. If guidance is still needed, keep it short and scoped to the affected directory.