# =============================================================================
# apps/1password/validate.zsh -- read back the 1Password ssh agent
#
# Purpose:      Sourced by tasks/validate.zsh; default.nix registers it always
#               (1Password is a base app). The login shell's SSH_AUTH_SOCK is
#               the 1Password agent (env.zsh), and the agent offers the
#               profile's public key.
# Depends on:   tasks/validate.zsh (check, fail, warn, $CHECKOUT,
#               $PROFILE_DIR); ssh-add.
# Side effects: none.
# =============================================================================

if [[ "${SSH_AUTH_SOCK:-}" == *2BUA8C4S2C.com.1password* ]]; then
  check "SSH_AUTH_SOCK is the 1Password agent (env.d)"
else
  fail "SSH_AUTH_SOCK is '${SSH_AUTH_SOCK:-}', expected the 1Password agent socket (env.d/1password.zsh)"
fi
pub="$CHECKOUT/$PROFILE_DIR/key.pub"
body=$(awk '$1 ~ /^(ssh-|ecdsa-|sk-)/ {print $2; exit}' "$pub" 2>/dev/null || true)
if [[ -z "$body" ]]; then
  warn "no real public key at $PROFILE_DIR/key.pub, ssh-add check skipped"
elif ssh-add -L 2>/dev/null | awk '$1 ~ /^(ssh-|ecdsa-|sk-)/ {print $2}' | grep -qF "$body"; then
  check "ssh-add -L offers $PROFILE_DIR/key.pub"
else
  fail "ssh-add -L does not offer $PROFILE_DIR/key.pub"
fi
