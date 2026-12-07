# Disposable smoke-test environment for the Ubuntu path. Builds the repo's
# working tree (not a git clone - so uncommitted changes get tested too) into
# a throwaway container and runs the real bootstrap script against it, the
# same way a fresh Ubuntu machine would. macOS-specific tasks (scutil,
# osx_defaults, pmset - see roles/system) can't run in a Linux container, so
# this only ever validates the Ubuntu path; see .github/workflows/
# smoke-test.yml for a real macOS runner.
#
# Usage:
#   docker build -t dotfiles-smoke-test .
#   docker run --rm dotfiles-smoke-test
#   # or, to test just one/a few roles instead of everything:
#   docker run --rm dotfiles-smoke-test ./bin/install.sh --no-clone --no-ask-become-pass --tags git,mise,zsh,starship

FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive TZ=Etc/UTC

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        sudo curl git ca-certificates gnupg locales tzdata wget ncurses-bin \
    && locale-gen en_US.UTF-8 \
    && rm -rf /var/lib/apt/lists/*

ENV LANG=en_US.UTF-8 LANGUAGE=en_US:en LC_ALL=en_US.UTF-8
# bin/install.sh and bin/cleanup.sh use tput for spinner/cursor control,
# which needs $TERM set - `docker run` without `-t` allocates no TTY, so
# without this every tput call fails with "No value for $TERM and no -T
# specified" (confirmed). xterm is always present in the base ncurses
# terminfo db, unlike e.g. xterm-256color which needs ncurses-term.
ENV TERM=xterm

ARG USERNAME=dotfiles
RUN useradd --create-home --shell /bin/bash "$USERNAME" \
    && echo "$USERNAME ALL=(ALL) NOPASSWD:ALL" > "/etc/sudoers.d/$USERNAME" \
    && chmod 0440 "/etc/sudoers.d/$USERNAME"

USER $USERNAME
WORKDIR /home/$USERNAME/dotfiles
COPY --chown=$USERNAME:$USERNAME . .

# Full install by default; override the command (see Usage above) to scope
# it to specific tags for a faster local iteration loop.
CMD ["./bin/install.sh", "--no-clone", "--no-ask-become-pass"]
