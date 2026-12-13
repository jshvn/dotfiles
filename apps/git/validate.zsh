# =============================================================================
# apps/git/validate.zsh -- read back git's identity and the agent signing key
#
# Purpose:      Sourced by tasks/validate.zsh; default.nix registers it always
#               (git is a base app). This checkout commits with the email the
#               profile's git overlay sets. On a Mac that records its agent
#               keys (machines/<name>.pub), an agent signs through git's
#               signing program with the Mac's agent signing key, and
#               allowed_signers trusts it as agent@<name>.
# Depends on:   tasks/validate.zsh (j, check, fail, warn, $CHECKOUT,
#               $PROFILE_DIR); git; ssh-keygen; apps/git/sign.zsh.
# Side effects: a temp message and its signature, removed.
# =============================================================================

# where git reads its own config, and where the switch links the overlay and the signing program
typeset -r GIT_CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/git"
expected_email=$(git config -f "$CHECKOUT/$PROFILE_DIR/git" user.email 2>/dev/null || true)
if [[ -z "$expected_email" ]]; then
  warn "$PROFILE_DIR/git sets no user.email, git email check skipped"
else
  actual_email=$(git -C "$CHECKOUT" config user.email 2>/dev/null || true)
  if [[ "$actual_email" == "$expected_email" ]]; then
    check "git user.email = $expected_email (this checkout, through $GIT_CONFIG_DIR/profile)"
  else
    fail "git user.email in this checkout: expected '$expected_email', got '$actual_email'"
  fi
fi

# The Mac's agent signing key, on a Mac with a record (machines/<name>.pub; docs/MACHINES.md
# makes the keys). It is read back the way an agent meets it: through git's signing program,
# with AI_AGENT set, which is all that makes a process an agent.
agent_host=$(j .names.LocalHostName)
agent_signing="$HOME/.ssh/id_ecdsa_sk_rk_agent-signing"
if [[ ! -f "$CHECKOUT/machines/$agent_host.pub" ]]; then
  warn "no machines/$agent_host.pub: this Mac's agent keys are not recorded, agent key checks skipped"
  return 0
fi
# the repo's script, as an agent, signs in place of the key git names, and the signature is one
# allowed_signers trusts as this Mac's
agent_msg=$(mktemp)
print -r -- dotfiles-validate > "$agent_msg"
if [[ ! -f "$agent_signing" ]]; then
  fail "agent signing key: no handle at $agent_signing; export it, or make the key (docs/MACHINES.md)"
elif ! AI_AGENT=validate zsh "$CHECKOUT/apps/git/sign.zsh" -Y sign -n git \
    -f "$CHECKOUT/$PROFILE_DIR/key.pub" "$agent_msg" >/dev/null 2>&1; then
  fail "agent signing key: git's signing program cannot sign as an agent with $agent_signing; export the handle again, or make the key again if the Secure Enclave has lost it (docs/MACHINES.md)"
elif ssh-keygen -q -Y verify -n git -I "agent@$agent_host" -f "$GIT_CONFIG_DIR/allowed_signers" \
    -s "$agent_msg.sig" < "$agent_msg" >/dev/null 2>&1; then
  check "agent signing key: an agent's commit is signed as agent@$agent_host (machines/$agent_host.pub)"
else
  fail "agent signing key: allowed_signers does not trust this Mac's key as agent@$agent_host; run task install, or record $agent_signing.pub in machines/$agent_host.pub"
fi
rm -f "$agent_msg" "$agent_msg.sig"
if [[ "$(git config --global --get --path gpg.ssh.program 2>/dev/null || true)" == "$GIT_CONFIG_DIR/sign.zsh" ]]; then
  check "git signs through $GIT_CONFIG_DIR/sign.zsh"
else
  fail "git's gpg.ssh.program is not $GIT_CONFIG_DIR/sign.zsh, so an agent's commit would not use the agent key"
fi
