# =============================================================================
# apps/grok-build/validate.zsh -- read back the grok binary
#
# Purpose:      Sourced by tasks/validate.zsh while the app is on (default.nix
#               registers it). The grok-build cask puts `grok` on PATH.
# Depends on:   tasks/validate.zsh (check, fail).
# Side effects: none.
# =============================================================================

if command -v grok >/dev/null 2>&1; then
  check "grok on PATH"
else
  fail "grok missing (the grok-build cask)"
fi
