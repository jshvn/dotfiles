#!/usr/bin/env zsh

# =============================================================================
# tasks/tests/validate.zsh -- smoke test for three read-backs in tasks/validate.zsh
#
# Purpose:      Run the real validate against a small declaration, with fake
#               defaults, unzip, brew, pmset and swift answering from a
#               sandbox. A dictionary that matches (keys in another order,
#               1000.0 declared and 1000 read back) and a matching list check;
#               a dictionary that differs and one that is absent cross; none
#               goes through the scalar compare. Each managed Firefox
#               preference on the fake Sync list (one split across lines, as
#               in firefox.js) warns; an unmanaged or unlisted one does not.
#               Display sleep at the declared value on two power sources
#               checks. The agent key check warns for a machine with no
#               machines/<name>.pub; in three more runs whose checkout has one,
#               it crosses with one message when the home has no handle, another
#               when ssh-keygen cannot sign, and a third when the signature is
#               not trusted. Only those lines are
#               asserted: the rest of validate runs against nothing, and its
#               exit code is ignored.
# Depends on:   DOTFILEDIR env var (exported by Taskfile.yml); macOS
#               (validate reads dscl and scutil); tasks/validate.zsh;
#               tasks/messages.zsh; plutil; jq.
# Side effects: creates a sandbox under mktemp -d, removed via trap.
# =============================================================================

set -euo pipefail

: "${DOTFILEDIR:?DOTFILEDIR must be set (run via task test)}"
source "${DOTFILEDIR}/tasks/messages.zsh"

typeset -i failures=0
sandbox=$(mktemp -d "${TMPDIR:-/tmp}/validate-test.XXXXXX")
trap 'rm -rf "$sandbox"' EXIT INT TERM
mkdir -p "$sandbox/bin" "$sandbox/plist" "$sandbox/state"

# --- the fakes: defaults export serves $SANDBOX/plist/<domain>.plist; unzip prints a Sync list and
# exits 2, as it does on omni.ja; brew finds nothing; pmset reports display sleep 10 on battery
# and on AC; swift's display check exits 2, no active built-in panel; ssh-keygen signs only
# when SIGN_OK is set and verifies nothing, so a run can lose the key or lose the trust; ssh -G
# answers as the real one does, the agent login key for an agent and the 1Password agent
# otherwise ---
print -r -- '#!/bin/sh
[ "$1" = export ] && [ -f "$SANDBOX/plist/$2.plist" ] && exec cat "$SANDBOX/plist/$2.plist"; exit 1' > "$sandbox/bin/defaults"
print -r -- '#!/bin/sh
printf "%s\n" "pref(\"services.sync.prefs.sync.browser.synced\", true);" \
  "pref(\"services.sync.prefs.sync.browser.other\", true);" \
  "pref(" "  \"services.sync.prefs.sync.browser.wrapped\"," "  true" ");"
exit 2' > "$sandbox/bin/unzip"
print -r -- '#!/bin/sh
exit 1' > "$sandbox/bin/brew"
print -r -- '#!/bin/sh
printf "%s\n" "Battery Power:" " displaysleep         10" "AC Power:" " displaysleep         10"' > "$sandbox/bin/pmset"
print -r -- '#!/bin/sh
echo "no active built-in panel"; exit 2' > "$sandbox/bin/swift"
print -r -- '#!/bin/sh
case " $* " in *" -G "*) ;; *) exit 1 ;; esac
if [ -n "$AI_AGENT" ]; then
  printf "%s\n" "identityagent none" "identityfile ~/.ssh/id_ecdsa_sk_rk_agent-login"
else
  printf "%s\n" "identityagent /1password.sock" "identityfile ~/.ssh/profile.pub"
fi' > "$sandbox/bin/ssh"
print -r -- '#!/bin/sh
case " $* " in *" -Y sign "*) [ -n "$SIGN_OK" ] && { cat >/dev/null; echo signature; exit 0; } ;; esac
exit 1' > "$sandbox/bin/ssh-keygen"
chmod +x "$sandbox/bin/"*

# --- the live side: Same and List hold what is declared, Changed differs, Absent is missing ---
print -r -- '<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>Same</key><dict><key>s</key><string>a\b"c</string><key>r</key><real>1000</real><key>n</key><integer>5</integer><key>t</key><true/></dict>
<key>List</key><array><string>a</string><string>b</string></array>
<key>Changed</key><dict><key>n</key><integer>4</integer></dict>
</dict></plist>' > "$sandbox/plist/test.dict.plist"
declared=$(jq -n '{
  dotfiles: {checkout: "/nonexistent", profile: "none", links: {}, apps: {firefox: {enable: true}}, system: {display: true}},
  displaySleep: 10, hostName: "smoke",
  defaults: {CustomUserPreferences: {
    "test.dict": {Same: {t: true, n: 5, r: 1000.0, s: "a\\b\"c"}, List: ["a", "b"], Changed: {n: 5}, Absent: {n: 1}},
    "org.mozilla.firefox": {Preferences: {"browser.synced": {}, "browser.wrapped": {}, "browser.local": {}}}}},
  casks: [], brewfile: ""}')

out=$(SANDBOX="$sandbox" PATH="$sandbox/bin:$PATH" DOTFILES_STATE="$sandbox/state" \
  zsh "$DOTFILEDIR/tasks/validate.zsh" <<< "$declared" 2>&1) || true

# expect NAME PATTERN [absent]: the pattern is in validate's output, or with absent, is not
expect() {
  local found=0 want=1
  grep -qE -- "$2" <<< "$out" && found=1
  [[ "${3:-}" == absent ]] && want=0
  if (( found == want )); then
    check "validate.$1"
  else
    cross "validate.$1: expected /$2/ ${3:-present}"
    failures+=1
  fi
}
expect dict-same 'test\.dict\.Same matches the declaration'
expect list-same 'test\.dict\.List matches the declaration'
expect dict-changed 'test\.dict\.Changed: differs'
expect dict-absent 'test\.dict\.Absent: differs'
expect dict-not-scalar "test\.dict\.(Same|List): expected" absent
expect sync-carried 'Sync now carries browser\.synced'
expect sync-wrapped 'Sync now carries browser\.wrapped'
expect sync-local 'carries browser\.local' absent
expect sync-unmanaged 'carries browser\.other' absent
expect display-sleep 'display\.sleep = 10 min on every power source'
expect agent-key-unrecorded 'no machines/smoke\.pub: this Mac.s agent keys are not recorded'

# --- three more runs: the checkout records an agent key for this machine and carries git's
# signing program. A home without the handle; then a home with it where nothing can sign; then
# one where the key signs and allowed_signers does not trust it, as before a Mac's first switch ---
mkdir -p "$sandbox/checkout/machines" "$sandbox/checkout/apps/git" "$sandbox/home/.ssh" "$sandbox/empty-home"
print -r -- 'sk-ecdsa-sha2-nistp256@openssh.com AAAA ssh:' > "$sandbox/checkout/machines/smoke.pub"
cp "$DOTFILEDIR/apps/git/sign.zsh" "$sandbox/checkout/apps/git/sign.zsh"
: > "$sandbox/home/.ssh/id_ecdsa_sk_rk_agent-signing"
: > "$sandbox/home/.ssh/id_ecdsa_sk_rk_agent-login"
# git's config sits under an XDG_CONFIG_HOME that is not the default, so a row that reads
# the default path in place of the variable finds nothing
mkdir -p "$sandbox/home/xdg/git"
print -r -- "[gpg \"ssh\"]
    program = $sandbox/home/xdg/git/sign.zsh" > "$sandbox/home/xdg/git/config"
recorded=$(jq --arg c "$sandbox/checkout" '.dotfiles.checkout = $c' <<< "$declared")
# run HOME-DIR [VAR=VALUE]: validate against the recording checkout, with that home
run() {
  local home="$sandbox/$1"
  shift
  out=$(env "$@" HOME="$home" XDG_CONFIG_HOME="$home/xdg" SANDBOX="$sandbox" PATH="$sandbox/bin:$PATH" DOTFILES_STATE="$sandbox/state" \
    zsh "$DOTFILEDIR/tasks/validate.zsh" <<< "$recorded" 2>&1) || true
}
run empty-home
expect agent-key-no-handle 'agent signing key: no handle at .*export it, or make the key'
run home
expect agent-key-lost "agent signing key: git's signing program cannot sign as an agent with .*export the handle again"
run home SIGN_OK=1
expect agent-key-untrusted "agent signing key: allowed_signers does not trust this Mac's key as agent@smoke; run task install"
expect agent-git-program 'git signs through .*/home/xdg/git/sign\.zsh'
expect agent-ssh-selection 'ssh offers github\.com the agent login key for an agent, and not for Josh'

(( failures == 0 )) || print -r -- "$out" | sed 's/^/      /'
exit $failures
