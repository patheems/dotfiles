# Documentation

Deeper reference material that didn't belong in the root `README.md`. Start
there for the overview - its
[Notable Tools](../README.md#-notable-tools) section highlights the main
tools by category, but it's not the full list; run
`./bin/cleanup.sh --list` to see every role - then come here for details.

- **[QUICKSTART.md](QUICKSTART.md)** - fastest path from a fresh machine to a
  finished install, including one-time Proton Pass setup.
- **[CONFIGURATION.md](CONFIGURATION.md)** - full reference for
  `group_vars/all.yml` and per-machine `group_vars/<name>.yml` files.
- **[ROLES.md](ROLES.md)** - how to add a new role: the OS-dispatch pattern,
  sudo-fallback pattern, config deployment, and cleanup metadata.
- **[role-template/](role-template/)** - copy-paste starting point for a new
  role; see "Starting from the template" in `ROLES.md`.
- **[CLEANUP.md](CLEANUP.md)** - `bin/cleanup.sh` usage reference (listing,
  targeted uninstall, tags, dry-run).
- **[TROUBLESHOOTING.md](TROUBLESHOOTING.md)** - fixes for the errors you're
  actually likely to hit with this repo (bootstrap, Proton Pass, sudo).

For repo-specific landmines (things that will bite you but aren't obvious
from reading the code), see `../AGENTS.md`. For per-directory implementation
notes aimed at future Claude Code sessions, see `../bin/CLAUDE.md`.