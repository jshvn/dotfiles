#!/bin/zsh -f

# =============================================================================
# apps/git/sign.zsh -- git's signing program: Josh through 1Password, an agent
#                      with the Mac's own key
#
# Purpose:      git runs this for every signature it makes or checks
#               (gpg.ssh.program in apps/git/config). A process is an agent
#               when AI_AGENT is set and not 0, false, no or off: the variable
#               agent programs set on what they run. For an agent, on a Mac
#               that has the agent signing key, ssh-keygen signs with that key
#               in place of the one git named, and no ssh agent is asked.
#               For anyone else the arguments go to 1Password's signer
#               untouched.
# Depends on:   the 1Password app (apps/1password/); ssh-keygen; on a Mac with
#               agent keys, the handle ~/.ssh/id_ecdsa_sk_rk_agent-signing and
#               its .pub (docs/MACHINES.md) and Apple's provider library.
# Side effects: replaces itself with the signer it picks; that signer writes
#               the signature file git asked for. Runs with -f, so no zsh
#               startup file can print into what git reads back.
# =============================================================================

set -euo pipefail

typeset -r onepassword=/Applications/1Password.app/Contents/MacOS/op-ssh-sign
typeset -r handle="$HOME/.ssh/id_ecdsa_sk_rk_agent-signing"

case "${AI_AGENT:-}" in
  ''|0|false|no|off) exec "$onepassword" "$@" ;;
esac
[[ -f "$handle" ]] || exec "$onepassword" "$@"

typeset -a args=("$@")
# git names the key with -f when it signs, and adds -U (use an ssh agent) when that key is a
# literal; on a verify call -f names allowed_signers
if [[ "${1:-} ${2:-}" == "-Y sign" ]]; then
  integer i=${args[(i)-f]}
  (( i < $#args )) && args[i+1]="$handle.pub"
  args=("${(@)args:#-U}")
fi
# An empty SSH_AUTH_SOCK keeps ssh-keygen from asking the 1Password agent for the key first:
# the Secure Enclave holds it, and the provider library is how ssh-keygen reaches it.
SSH_AUTH_SOCK= SSH_SK_PROVIDER=/usr/lib/ssh-keychain.dylib exec ssh-keygen "${args[@]}"
