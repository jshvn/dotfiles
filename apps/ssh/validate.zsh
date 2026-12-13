# =============================================================================
# apps/ssh/validate.zsh -- read back the agent login key and who ssh offers it for
#
# Purpose:      Sourced by tasks/validate.zsh; default.nix registers it always
#               (ssh is a base app). On a Mac that records its agent keys
#               (machines/<name>.pub), the Mac can sign with its agent login
#               key, and ssh offers github.com that key for an agent and the
#               1Password agent for Josh.
# Depends on:   tasks/validate.zsh (j, check, fail, warn, $CHECKOUT); ssh;
#               ssh-keygen.
# Side effects: none.
# =============================================================================

# The Mac's agent login key, on a Mac with a record (machines/<name>.pub; docs/MACHINES.md makes
# the keys), read back the way an agent meets it: through the ssh config, with AI_AGENT set,
# which is all that makes a process an agent. The key signs, and ssh picks it for an agent and
# the 1Password agent for Josh. Which hosts trust it is jgrid.net's and GitHub's to say.
agent_host=$(j .names.LocalHostName)
agent_login="$HOME/.ssh/id_ecdsa_sk_rk_agent-login"
if [[ ! -f "$CHECKOUT/machines/$agent_host.pub" ]]; then
  warn "no machines/$agent_host.pub: this Mac's agent keys are not recorded, agent key checks skipped"
  return 0
fi
if [[ ! -f "$agent_login" ]]; then
  fail "agent login key: no handle at $agent_login; export it, or make the key (docs/MACHINES.md)"
elif print -r -- dotfiles-validate | SSH_AUTH_SOCK= SSH_SK_PROVIDER=/usr/lib/ssh-keychain.dylib \
    ssh-keygen -q -Y sign -n git -f "$agent_login.pub" >/dev/null 2>&1; then
  check "agent login key: this Mac can sign with it"
else
  fail "agent login key: this Mac cannot sign with $agent_login; export the handle again, or make the key again if the Secure Enclave has lost it (docs/MACHINES.md)"
fi
agent_ssh=$(AI_AGENT=validate ssh -G -T github.com 2>/dev/null || true)
if grep -q '^identityfile .*id_ecdsa_sk_rk_agent-login$' <<< "$agent_ssh" \
    && grep -qx 'identityagent none' <<< "$agent_ssh" \
    && ! env -u AI_AGENT ssh -G -T github.com 2>/dev/null | grep -q 'id_ecdsa_sk_rk_agent-login$'; then
  check "ssh offers github.com the agent login key for an agent, and not for Josh"
else
  fail "ssh does not pick the agent login key for an agent only (apps/ssh/config tags the connection, the profile's ssh file names the hosts)"
fi
