#!/usr/bin/env zsh

# =============================================================================
# apps/ssh/validate.test.zsh -- ssh's read-back, against fakes
#
# Purpose:      Run the real validate in the shared sandbox with ssh's
#               read-back registered, on a Mac that records an agent key,
#               where ssh -G answers as the real one does: the agent login key
#               for an agent and the 1Password agent otherwise. Only that line
#               is asserted. The home holds no login key handle, so the
#               read-back never asks the real ssh-keygen to sign.
# Depends on:   DOTFILEDIR env var (exported by Taskfile.yml);
#               tasks/validate-sandbox.zsh; apps/ssh/validate.zsh; jq.
# Side effects: creates a sandbox under mktemp -d, removed via trap.
# =============================================================================

set -euo pipefail

: "${DOTFILEDIR:?DOTFILEDIR must be set (run via task test)}"
source "${DOTFILEDIR}/tasks/validate-sandbox.zsh"

fake ssh 'case " $* " in *" -G "*) ;; *) exit 1 ;; esac
if [ -n "$AI_AGENT" ]; then
  printf "%s\n" "identityagent none" "identityfile ~/.ssh/id_ecdsa_sk_rk_agent-login"
else
  printf "%s\n" "identityagent /1password.sock" "identityfile ~/.ssh/profile.pub"
fi'
mkdir -p "$checkout/machines"
print -r -- 'sk-ecdsa-sha2-nistp256@openssh.com AAAA ssh:' > "$checkout/machines/smoke.pub"

validate "$(declaration '.dotfiles.validate.ssh = "apps/ssh/validate.zsh"')"
expect agent-ssh-selection 'ssh offers github\.com the agent login key for an agent, and not for Josh'

finish
