#!/usr/bin/env zsh

# =============================================================================
# apps/git/validate.test.zsh -- git's read-back, against fakes
#
# Purpose:      Run the real validate in the shared sandbox with git's
#               read-back registered, through the Mac's agent signing key: a
#               Mac with no record of it (machines/<name>.pub); then, with the
#               record, a home without the key's handle, a key that cannot
#               sign, and a key that signs where allowed_signers does not
#               trust it, as before a Mac's first switch, with git's signing
#               program read from an XDG_CONFIG_HOME that is not the default.
#               Only those lines are asserted.
# Depends on:   DOTFILEDIR env var (exported by Taskfile.yml);
#               tasks/validate-sandbox.zsh; apps/git/validate.zsh;
#               apps/git/sign.zsh; jq.
# Side effects: creates a sandbox under mktemp -d, removed via trap.
# =============================================================================

set -euo pipefail

: "${DOTFILEDIR:?DOTFILEDIR must be set (run via task test)}"
source "${DOTFILEDIR}/tasks/validate-sandbox.zsh"

# ssh-keygen signs only when SIGN_OK is set and verifies nothing, so a run can lose the key or
# lose the trust
fake ssh-keygen 'case " $* " in *" -Y sign "*) [ -n "$SIGN_OK" ] && { cat >/dev/null; echo signature; exit 0; } ;; esac
exit 1'
declared=$(declaration '.dotfiles.validate.git = "apps/git/validate.zsh"')

validate "$declared"
expect agent-key-unrecorded 'no machines/smoke\.pub: this Mac.s agent keys are not recorded'

# the checkout records an agent key for this machine and carries git's signing program
mkdir -p "$checkout/machines" "$checkout/apps/git" "$home/.ssh" "$sandbox/empty-home"
print -r -- 'sk-ecdsa-sha2-nistp256@openssh.com AAAA ssh:' > "$checkout/machines/smoke.pub"
cp "$DOTFILEDIR/apps/git/sign.zsh" "$checkout/apps/git/sign.zsh"
: > "$home/.ssh/id_ecdsa_sk_rk_agent-signing"
# git's config sits under an XDG_CONFIG_HOME that is not the default, so a read-back that reads
# the default path in place of the variable finds nothing
mkdir -p "$home/xdg/git"
print -r -- "[gpg \"ssh\"]
    program = $home/xdg/git/sign.zsh" > "$home/xdg/git/config"
validate "$declared" HOME="$sandbox/empty-home" XDG_CONFIG_HOME="$sandbox/empty-home/xdg"
expect agent-key-no-handle 'agent signing key: no handle at .*export it, or make the key'
validate "$declared" XDG_CONFIG_HOME="$home/xdg"
expect agent-key-lost "agent signing key: git's signing program cannot sign as an agent with .*export the handle again"
validate "$declared" XDG_CONFIG_HOME="$home/xdg" SIGN_OK=1
expect agent-key-untrusted "agent signing key: allowed_signers does not trust this Mac's key as agent@smoke; run task install"
expect agent-git-program 'git signs through .*/home/xdg/git/sign\.zsh'

finish
