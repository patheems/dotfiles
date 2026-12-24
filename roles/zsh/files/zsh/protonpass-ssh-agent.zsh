# Use Proton Pass's own SSH agent instead of the macOS one.
# Starts the daemon if it isn't running and points SSH_AUTH_SOCK at its
# socket; keys come straight from Proton Pass and are refreshed every 30s.
# Without pass-cli this does nothing; if pass-cli isn't logged in the
# daemon won't start and SSH finds no agent.
if command -v pass-cli >/dev/null 2>&1; then
  pass-cli ssh-agent daemon status 2>/dev/null | grep -qE '^Status:[[:space:]]+running' \
    || pass-cli ssh-agent daemon start --socket-path ~/.ssh/proton-pass-agent.sock >/dev/null 2>&1
  export SSH_AUTH_SOCK=~/.ssh/proton-pass-agent.sock
fi
