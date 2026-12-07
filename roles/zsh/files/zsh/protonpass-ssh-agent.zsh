# Load SSH keys stored in Proton Pass into the running ssh-agent.
# Private key material never touches disk - pass-cli hands it to the
# agent directly. Runs in the background so it never delays shell startup;
# no-ops silently if pass-cli isn't installed/authenticated yet.
if command -v pass-cli >/dev/null 2>&1 && [[ -n "$SSH_AUTH_SOCK" ]]; then
  (pass-cli ssh-agent load >/dev/null 2>&1 &)
fi
