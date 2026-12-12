#!/usr/bin/env zsh

# =============================================================================
# tasks/tests/agent-keys.zsh -- smoke test for who gets the Mac's agent keys
#
# Purpose:      A process is an agent when AI_AGENT is set (and not 0, false,
#               no or off). Two things read it, and both are run here.
#               git's signing program, apps/git/sign.zsh: for an agent on a
#               Mac with the signing key's handle it signs with that key
#               whatever key git named, empties SSH_AUTH_SOCK and sets the
#               provider, and leaves a verify call's arguments alone; for
#               anyone else, or without the handle, it hands the untouched
#               arguments to the other signer. One case signs for real with a
#               file key standing in for the handle.
#               The ssh config, resolved with `ssh -G`: an agent's connection
#               to a *.jgrid.net host (plain or -ssh name, which keeps its
#               ProxyCommand) or to github.com offers only the login key's
#               handle and uses no agent; without the marker, without the
#               handle, or for any other host, ssh stays on the 1Password
#               agent, and a fleet host is offered the profile's key.
# Depends on:   DOTFILEDIR env var (exported by Taskfile.yml); ssh;
#               ssh-keygen; apps/git/sign.zsh; apps/ssh/config;
#               profiles/personal/ssh; tasks/messages.zsh.
# Side effects: creates a sandbox under mktemp -d, removed via trap. Connects
#               to nothing: ssh -G only prints the options it would use.
# =============================================================================

set -euo pipefail

: "${DOTFILEDIR:?DOTFILEDIR must be set (run via task test)}"
source "${DOTFILEDIR}/tasks/messages.zsh"

typeset -i failures=0
sandbox=$(mktemp -d "${TMPDIR:-/tmp}/agent-keys-test.XXXXXX")
trap 'rm -rf "$sandbox"' EXIT INT TERM

# expect NAME TEXT PATTERN [absent]
expect() {
  local found=0 want=1
  grep -qE -- "$3" <<< "$2" && found=1
  [[ "${4:-}" == absent ]] && want=0
  if (( found == want )); then
    check "agent-keys.$1"
  else
    cross "agent-keys.$1: expected /$3/ ${4:-present}"
    failures+=1
  fi
}

# Two homes: one holds both handles, one holds neither. The handles are ordinary file keys here.
mkdir -p "$sandbox/with/.ssh" "$sandbox/without/.ssh" "$sandbox/bin"
ssh-keygen -q -t ed25519 -N '' -C handle -f "$sandbox/with/.ssh/id_ecdsa_sk_rk_agent-signing"
ssh-keygen -q -t ed25519 -N '' -C named -f "$sandbox/named"
: > "$sandbox/with/.ssh/id_ecdsa_sk_rk_agent-login"

# --- git's signing program -------------------------------------------------------------
# The repo's script, with the one path to 1Password's signer pointed at a stand-in that
# prints what it was given.
print -r -- '#!/bin/sh
echo "other-signer $*"' > "$sandbox/other-signer"
print -r -- '#!/bin/sh
echo "ssh-keygen sock=[$SSH_AUTH_SOCK] provider=[$SSH_SK_PROVIDER] $*"' > "$sandbox/bin/ssh-keygen"
chmod +x "$sandbox/other-signer" "$sandbox/bin/ssh-keygen"
script=$(<"$DOTFILEDIR/apps/git/sign.zsh")
print -r -- "${script//\/Applications\/1Password.app\/Contents\/MacOS\/op-ssh-sign/$sandbox/other-signer}" > "$sandbox/sign.zsh"
if ! grep -qF "$sandbox/other-signer" "$sandbox/sign.zsh"; then
  cross "agent-keys: apps/git/sign.zsh does not name 1Password's signer where this test expects it"
  exit 1
fi

# sign HOME-DIR MARKER ARGS...: run the script as git would; MARKER empty means unset. The
# stand-in ssh-keygen is first on PATH, and a socket is set so the script has one to drop.
sign() {
  local home="$sandbox/$1" marker="$2"
  shift 2
  if [[ -n "$marker" ]]; then
    HOME="$home" AI_AGENT="$marker" SSH_AUTH_SOCK=/nonexistent/agent.sock PATH="$sandbox/bin:$PATH" zsh "$sandbox/sign.zsh" "$@" 2>&1
  else
    env -u AI_AGENT HOME="$home" SSH_AUTH_SOCK=/nonexistent/agent.sock PATH="$sandbox/bin:$PATH" zsh "$sandbox/sign.zsh" "$@" 2>&1
  fi || true
}
typeset -r SIGN_ARGS=(-Y sign -n git -f "$sandbox/named.pub" "$sandbox/message")
print -r -- message > "$sandbox/message"

out=$(sign with some-agent $SIGN_ARGS)
expect sign.agent.key "$out" "^ssh-keygen .* -f $sandbox/with/\.ssh/id_ecdsa_sk_rk_agent-signing\.pub $sandbox/message$"
expect sign.agent.no-socket "$out" 'sock=\[\]'
expect sign.agent.provider "$out" 'provider=\[/usr/lib/ssh-keychain\.dylib\]'

out=$(sign with some-agent -Y find-principals -f "$sandbox/allowed" -s "$sandbox/message.sig")
expect sign.agent.verify-untouched "$out" "^ssh-keygen .* -Y find-principals -f $sandbox/allowed -s $sandbox/message\.sig$"

out=$(sign with "" $SIGN_ARGS)
expect sign.human "$out" "^other-signer -Y sign -n git -f $sandbox/named\.pub $sandbox/message$"
out=$(sign with 0 $SIGN_ARGS)
expect sign.marker-zero "$out" '^other-signer '
for off in false no off; do
  out=$(sign with $off $SIGN_ARGS)
  expect sign.marker-$off "$out" '^other-signer '
done
# git adds -U when the key it names is a literal, which tells ssh-keygen to use an ssh agent
out=$(sign with some-agent -Y sign -n git -f "$sandbox/named.pub" -U "$sandbox/message")
expect sign.agent.no-agent-flag "$out" ' -U ' absent
out=$(sign without some-agent $SIGN_ARGS)
expect sign.agent-no-handle "$out" '^other-signer '

# For real: the script, the real ssh-keygen, and the file key as the handle. git named another
# key; the signature must be the handle's.
print -r -- "agent $(cut -d' ' -f1,2 "$sandbox/with/.ssh/id_ecdsa_sk_rk_agent-signing.pub")" > "$sandbox/allowed"
HOME="$sandbox/with" AI_AGENT=some-agent zsh "$sandbox/sign.zsh" $SIGN_ARGS >/dev/null 2>&1 || true
out=$(ssh-keygen -Y verify -f "$sandbox/allowed" -I agent -n git -s "$sandbox/message.sig" < "$sandbox/message" 2>&1 || true)
expect sign.agent.real-signature "$out" '^Good "git" signature for agent '

# --- the ssh config ----------------------------------------------------------------------
# ssh itself expands ~ from the account, so the include is pointed at the repo's profile here;
# the shell that runs the Match test uses $HOME.
config=$(<"$DOTFILEDIR/apps/ssh/config")
print -r -- "${config//Include ~\/.ssh\/profile/Include \"$DOTFILEDIR/profiles/personal/ssh\"}" > "$sandbox/config"
if ! grep -qF "Include \"$DOTFILEDIR/profiles/personal/ssh\"" "$sandbox/config"; then
  cross "agent-keys: apps/ssh/config has no 'Include ~/.ssh/profile' line to point at the repo"
  exit 1
fi

# resolve HOME-DIR MARKER HOST: the options ssh would use; MARKER empty means unset. A config
# ssh cannot parse ends the test here, with ssh's own message.
resolve() {
  if [[ -n "$2" ]]; then
    HOME="$sandbox/$1" AI_AGENT="$2" ssh -G -T -F "$sandbox/config" "$3"
  else
    env -u AI_AGENT HOME="$sandbox/$1" ssh -G -T -F "$sandbox/config" "$3"
  fi || { cross "agent-keys: ssh -G could not resolve $3 (above)"; exit 1; }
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
