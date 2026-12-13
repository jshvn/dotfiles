# =============================================================================
# system/security/validate.zsh -- read back the firewall and the screen lock
#
# Purpose:      Sourced by tasks/validate.zsh while the concern is on
#               (default.nix registers it). The application firewall is on,
#               and the screen lock, a setting made by hand
#               (docs/MACHINES.md), is immediate.
# Depends on:   tasks/validate.zsh (check, fail); socketfilterfw; sysadminctl.
# Side effects: none.
# =============================================================================

# --getglobalstate needs no sudo: "Firewall is enabled. (State = 1)", or State = 2 for on and
# block-all, both enabled; State = 0 is off
fw=$(/usr/libexec/ApplicationFirewall/socketfilterfw --getglobalstate 2>&1 || true)
if [[ "$fw" == *'(State = '[12]')'* ]]; then
  check "security.firewall = enabled"
else
  fail "security.firewall: expected enabled, got '${fw:-<unset>}'"
fi
# set by hand, once per Mac (docs/MACHINES.md): sysadminctl wants the account password on a
# tty to change it, and nothing to report it
lock=$(sysadminctl -screenLock status 2>&1 || true)
if [[ "$lock" == *'screenLock delay is immediate'* ]]; then
  check "security.screenLock = immediate"
else
  fail "security.screenLock: expected immediate, got '${lock##*\] }' (sysadminctl -screenLock immediate -password -)"
fi
