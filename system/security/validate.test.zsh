#!/usr/bin/env zsh

# =============================================================================
# system/security/validate.test.zsh -- the security read-back, against fakes
#
# Purpose:      Run the real validate in the shared sandbox with the security
#               concern's read-back registered, where sysadminctl reports a
#               screen lock that waits. Only that line is asserted: validate
#               calls socketfilterfw by its absolute path, which no fake on
#               PATH reaches, so the firewall line is the Mac's own.
# Depends on:   DOTFILEDIR env var (exported by Taskfile.yml);
#               tasks/validate-sandbox.zsh; system/security/validate.zsh; jq.
# Side effects: creates a sandbox under mktemp -d, removed via trap.
# =============================================================================

set -euo pipefail

: "${DOTFILEDIR:?DOTFILEDIR must be set (run via task test)}"
source "${DOTFILEDIR}/tasks/validate-sandbox.zsh"

fake sysadminctl 'echo "2026-01-01 00:00:00.000 sysadminctl[1:2] screenLock delay is 300 seconds" >&2'

validate "$(declaration '.dotfiles.validate.security = "system/security/validate.zsh"')"
expect screen-lock-waits 'security\.screenLock: expected immediate'

finish
