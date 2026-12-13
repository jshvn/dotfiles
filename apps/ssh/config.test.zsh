#!/usr/bin/env zsh

# =============================================================================
# apps/ssh/config.test.zsh -- smoke test for who gets the Mac's agent login key
#
# Purpose:      A process is an agent when AI_AGENT is set (and not 0, false,
#               no or off). The ssh config, apps/ssh/config, reads it, and is
#               resolved here with `ssh -G`: an agent's connection to a
#               *.jgrid.net host (plain or -ssh name, which keeps its
#               ProxyCommand) or to github.com offers only the login key's
#               handle and uses no agent; without the marker, without the
#               handle, or for any other host, ssh stays on the 1Password
#               agent, and a fleet host is offered the profile's key.
# Depends on:   DOTFILEDIR env var (exported by Taskfile.yml); ssh;
#               apps/ssh/config; profiles/personal/ssh; tasks/messages.zsh.
# Side effects: creates a sandbox under mktemp -d, removed via trap. Connects
#               to nothing: ssh -G only prints the options it would use.
# =============================================================================

set -euo pipefail

: "${DOTFILEDIR:?DOTFILEDIR must be set (run via task test)}"
source "${DOTFILEDIR}/tasks/messages.zsh"

typeset -i failures=0
sandbox=$(mktemp -d "${TMPDIR:-/tmp}/ssh-config-test.XXXXXX")
trap 'rm -rf "$sandbox"' EXIT INT TERM

# expect NAME TEXT PATTERN [absent]
expect() {
  local found=0 want=1
  grep -qE -- "$3" <<< "$2" && found=1
  [[ "${4:-}" == absent ]] && want=0
  if (( found == want )); then
    check "ssh-config.$1"
  else
    cross "ssh-config.$1: expected /$3/ ${4:-present}"
    failures+=1
  fi
}

# Two homes: one holds the login handle, one holds neither. The handle is an ordinary file here.
mkdir -p "$sandbox/with/.ssh" "$sandbox/without/.ssh"
: > "$sandbox/with/.ssh/id_ecdsa_sk_rk_agent-login"

# --- the ssh config ----------------------------------------------------------------------
# ssh itself expands ~ from the account, so the include is pointed at the repo's profile here;
# the shell that runs the Match test uses $HOME.
config=$(<"$DOTFILEDIR/apps/ssh/config")
print -r -- "${config//Include ~\/.ssh\/profile/Include \"$DOTFILEDIR/profiles/personal/ssh\"}" > "$sandbox/config"
if ! grep -qF "Include \"$DOTFILEDIR/profiles/personal/ssh\"" "$sandbox/config"; then
  cross "ssh-config: apps/ssh/config has no 'Include ~/.ssh/profile' line to point at the repo"
  exit 1
fi

# resolve HOME-DIR MARKER HOST: the options ssh would use; MARKER empty means unset. A config
# ssh cannot parse ends the test here, with ssh's own message.
resolve() {
  if [[ -n "$2" ]]; then
    HOME="$sandbox/$1" AI_AGENT="$2" ssh -G -T -F "$sandbox/config" "$3"
  else
    env -u AI_AGENT HOME="$sandbox/$1" ssh -G -T -F "$sandbox/config" "$3"
  fi || { cross "ssh-config: ssh -G could not resolve $3 (above)"; exit 1; }
}
typeset -r ONEPASSWORD='^identityagent .*2BUA8C4S2C\.com\.1password'
typeset -r HANDLE='^identityfile .*id_ecdsa_sk_rk_agent-login$'
typeset -r PROFILE_KEY='^identityfile .*profile\.pub$'

out=$(resolve with some-agent electrum.jgrid.net)
expect ssh.agent-fleet.no-agent "$out" '^identityagent none$'
expect ssh.agent-fleet.handle "$out" "$HANDLE"
expect ssh.agent-fleet.only-the-handle "$out" "$PROFILE_KEY" absent
expect ssh.agent-fleet.one-key "$(grep -c '^identityfile ' <<< "$out")" '^1$'
expect ssh.agent-fleet.provider "$out" '^securitykeyprovider /usr/lib/ssh-keychain\.dylib$'
expect ssh.agent-fleet.user "$out" '^user josh$'

out=$(resolve with some-agent electrum-ssh.jgrid.net)
expect ssh.agent-tunnel.no-agent "$out" '^identityagent none$'
expect ssh.agent-tunnel.handle "$out" "$HANDLE"
expect ssh.agent-tunnel.proxy "$out" '^proxycommand .*cloudflared\.zsh access ssh'

out=$(resolve with some-agent github.com)
expect ssh.agent-github.no-agent "$out" '^identityagent none$'
expect ssh.agent-github.handle "$out" "$HANDLE"
expect ssh.agent-github.one-key "$(grep -c '^identityfile ' <<< "$out")" '^1$'
expect ssh.agent-github.provider "$out" '^securitykeyprovider /usr/lib/ssh-keychain\.dylib$'

out=$(resolve with "" electrum.jgrid.net)
expect ssh.human-fleet.1password "$out" "$ONEPASSWORD"
expect ssh.human-fleet.profile-key "$out" "$PROFILE_KEY"
expect ssh.human-fleet.no-handle "$out" "$HANDLE" absent

out=$(resolve with "" github.com)
expect ssh.human-github.1password "$out" "$ONEPASSWORD"
expect ssh.human-github.no-handle "$out" "$HANDLE" absent

for off in 0 false no off; do
  out=$(resolve with $off electrum.jgrid.net)
  expect ssh.marker-$off.1password "$out" "$ONEPASSWORD"
done

out=$(resolve without some-agent electrum.jgrid.net)
expect ssh.agent-no-handle.1password "$out" "$ONEPASSWORD"
expect ssh.agent-no-handle.profile-key "$out" "$PROFILE_KEY"

out=$(resolve with some-agent example.com)
expect ssh.agent-elsewhere.1password "$out" "$ONEPASSWORD"
expect ssh.agent-elsewhere.no-handle "$out" "$HANDLE" absent

exit $failures
