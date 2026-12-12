#!/usr/bin/env zsh

# =============================================================================
# tasks/tests/ssh-agent-key.zsh -- smoke test for which key ssh picks for the fleet and GitHub
#
# Purpose:      Resolve the repo's ssh config with `ssh -G` and assert who gets
#               the Mac's agent login key. With Claude Code's environment
#               (SSH_SK_PROVIDER set) and the key's handle present, a
#               *.jgrid.net host gets the handle and no agent, on the plain
#               name and on the -ssh name, which keeps its ProxyCommand, and
#               so does github.com. Without the variable, without the handle,
#               or for any other host, ssh stays on the 1Password agent.
# Depends on:   DOTFILEDIR env var (exported by Taskfile.yml); ssh;
#               apps/ssh/config; profiles/personal/ssh; tasks/messages.zsh.
# Side effects: creates a sandbox under mktemp -d, removed via trap. Connects
#               to nothing: ssh -G only prints the options it would use.
# =============================================================================

set -euo pipefail

: "${DOTFILEDIR:?DOTFILEDIR must be set (run via task test)}"
source "${DOTFILEDIR}/tasks/messages.zsh"

typeset -i failures=0
sandbox=$(mktemp -d "${TMPDIR:-/tmp}/ssh-agent-key-test.XXXXXX")
trap 'rm -rf "$sandbox"' EXIT INT TERM

# Two homes for the shell that runs the Match test: one holds the handle, one does not. ssh
# itself expands ~ from the account, so the include is pointed at the repo's profile here.
mkdir -p "$sandbox/with/.ssh" "$sandbox/without/.ssh"
: > "$sandbox/with/.ssh/id_ecdsa_sk_rk_agent-login"
config=$(<"$DOTFILEDIR/apps/ssh/config")
print -r -- "${config//Include ~\/.ssh\/profile/Include \"$DOTFILEDIR/profiles/personal/ssh\"}" > "$sandbox/config"
if ! grep -qF "Include \"$DOTFILEDIR/profiles/personal/ssh\"" "$sandbox/config"; then
  cross "ssh-agent-key: apps/ssh/config has no 'Include ~/.ssh/profile' line to point at the repo"
  exit 1
fi

# resolve HOME-DIR PROVIDER HOST: the options ssh would use; PROVIDER empty means unset. A config
# ssh cannot parse ends the test here, with ssh's own message.
resolve() {
  if [[ -n "$2" ]]; then
    HOME="$sandbox/$1" SSH_SK_PROVIDER="$2" ssh -G -T -F "$sandbox/config" "$3"
  else
    env -u SSH_SK_PROVIDER HOME="$sandbox/$1" ssh -G -T -F "$sandbox/config" "$3"
  fi || { cross "ssh-agent-key: ssh -G could not resolve $3 (above)"; exit 1; }
}
# expect NAME OPTIONS PATTERN [absent]
expect() {
  local found=0 want=1
  grep -qE -- "$3" <<< "$2" && found=1
  [[ "${4:-}" == absent ]] && want=0
  if (( found == want )); then
    check "ssh-agent-key.$1"
  else
    cross "ssh-agent-key.$1: expected /$3/ ${4:-present}"
    failures+=1
  fi
}
typeset -r PROVIDER=/usr/lib/ssh-keychain.dylib
typeset -r ONEPASSWORD='^identityagent .*2BUA8C4S2C\.com\.1password'
typeset -r HANDLE='^identityfile .*id_ecdsa_sk_rk_agent-login$'

out=$(resolve with "$PROVIDER" electrum.jgrid.net)
expect agent-fleet.no-agent "$out" '^identityagent none$'
expect agent-fleet.handle "$out" "$HANDLE"
expect agent-fleet.provider "$out" '^securitykeyprovider /usr/lib/ssh-keychain\.dylib$'

out=$(resolve with "$PROVIDER" electrum-ssh.jgrid.net)
expect agent-tunnel.no-agent "$out" '^identityagent none$'
expect agent-tunnel.handle "$out" "$HANDLE"
expect agent-tunnel.proxy "$out" '^proxycommand .*cloudflared\.zsh access ssh'

out=$(resolve with "" electrum.jgrid.net)
expect human-fleet.1password "$out" "$ONEPASSWORD"
expect human-fleet.no-handle "$out" "$HANDLE" absent

out=$(resolve without "$PROVIDER" electrum.jgrid.net)
expect agent-no-handle.1password "$out" "$ONEPASSWORD"
expect agent-no-handle.no-handle "$out" "$HANDLE" absent

out=$(resolve with "$PROVIDER" github.com)
expect agent-github.no-agent "$out" '^identityagent none$'
expect agent-github.handle "$out" "$HANDLE"
expect agent-github.provider "$out" '^securitykeyprovider /usr/lib/ssh-keychain\.dylib$'

out=$(resolve with "" github.com)
expect human-github.1password "$out" "$ONEPASSWORD"
expect human-github.no-handle "$out" "$HANDLE" absent

out=$(resolve with "$PROVIDER" example.com)
expect agent-elsewhere.1password "$out" "$ONEPASSWORD"
expect agent-elsewhere.no-handle "$out" "$HANDLE" absent

exit $failures
