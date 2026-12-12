#!/usr/bin/env zsh

# =============================================================================
# tasks/tests/validate.zsh -- smoke test for the read-backs in tasks/validate.zsh
#
# Purpose:      Run the real validate against a small declaration, with a
#               sandbox home and checkout and fakes for the commands it reads
#               the Mac with. Each read-back is asserted where it can be
#               wrong, beside a case that is right: a switch missing from the
#               declaration; links (one that resolves, one that points
#               elsewhere, a plain file, a source the checkout lacks) and a
#               stray file in aliases.d; a generated home file, an /etc link,
#               the three names, the DNS servers; scalars (a bool, a number, a
#               string that differs, an unset key, a group with no domain) and
#               dictionaries (one that matches with its keys in another order
#               and 1000.0 read back as 1000, a list, one that differs, one
#               that is absent); the Dock (a percent-encoded tile, a spacer, a
#               folder shown another way); a hotkey off and one off only as a
#               string; a cask whose app is missing and one brew lacks; the
#               two by-hand settings; the Firefox Sync warning (a preference
#               split across lines, as in firefox.js); display sleep on two
#               power sources; and the agent keys (no record, no handle, a key
#               that cannot sign, a signature that is not trusted). Only those
#               lines are asserted: the rest of validate runs against nothing,
#               and its exit code is ignored.
# Depends on:   DOTFILEDIR env var (exported by Taskfile.yml); macOS (validate
#               reads dscl and PlistBuddy); tasks/validate.zsh;
#               tasks/messages.zsh; plutil; jq.
# Side effects: creates a sandbox under mktemp -d, removed via trap.
# =============================================================================

set -euo pipefail

: "${DOTFILEDIR:?DOTFILEDIR must be set (run via task test)}"
source "${DOTFILEDIR}/tasks/messages.zsh"

if [[ "$OSTYPE" != darwin* ]]; then
  info "validate: skipped, it reads macOS defaults"
  exit 0
fi

typeset -i failures=0
sandbox=$(mktemp -d "${TMPDIR:-/tmp}/validate-test.XXXXXX")
trap 'rm -rf "$sandbox"' EXIT INT TERM
home="$sandbox/home" checkout="$sandbox/checkout"
state="$home/.local/state/dotfiles"
mkdir -p "$sandbox"/{bin,plist,read/com.apple.dock,read/com.apple.LaunchServices/com.apple.launchservices.secure} \
  "$checkout/apps" "$home/.config" "$state/aliases.d"

# --- the fakes. defaults: export serves $SANDBOX/plist/<domain>.plist, to stdout or to the file
# named, and read serves $SANDBOX/read/<domain>/<key>; a domain or key with no file is unset.
# brew knows one installed cask and its app; scutil names the Mac smoke, but for HostName;
# networksetup has Wi-Fi alone, asking two servers; sysadminctl reports a screen lock that
# waits; unzip prints a Sync list and exits 2, as it does on omni.ja; pmset reports display
# sleep 10 on battery and on AC; swift's display check exits 2, no active built-in panel;
# ssh-keygen signs only when SIGN_OK is set and verifies nothing, so a run can lose the key or
# lose the trust; ssh -G answers as the real one does, the agent login key for an agent and
# the 1Password agent otherwise ---
print -r -- '#!/bin/sh
[ "$1" = -currentHost ] && shift
case "$1" in
  export)
    [ -f "$SANDBOX/plist/$2.plist" ] || exit 1
    if [ "$3" = - ]; then cat "$SANDBOX/plist/$2.plist"; else cp "$SANDBOX/plist/$2.plist" "$3"; fi ;;
  read) [ -f "$SANDBOX/read/$2/$3" ] && cat "$SANDBOX/read/$2/$3" || exit 1 ;;
  *) exit 1 ;;
esac' > "$sandbox/bin/defaults"
print -r -- '#!/bin/sh
[ "$1" = info ] && exec cat "$SANDBOX/brew-info.json"; exit 1' > "$sandbox/bin/brew"
print -r -- '{"casks": [{"token": "present", "artifacts": [{"app": ["DotfilesValidateSmoke.app"]}]}]}' > "$sandbox/brew-info.json"
print -r -- '#!/bin/sh
case "$2" in ComputerName|LocalHostName) echo smoke ;; HostName) echo other ;; *) exit 1 ;; esac' > "$sandbox/bin/scutil"
print -r -- '#!/bin/sh
case "$1" in
  -listallnetworkservices) printf "%s\n" "An asterisk (*) denotes that a network service is disabled." "Wi-Fi" ;;
  -getdnsservers) [ "$2" = Wi-Fi ] && printf "%s\n" 127.0.0.1 1.1.1.1 ;;
esac' > "$sandbox/bin/networksetup"
print -r -- '#!/bin/sh
echo "2026-01-01 00:00:00.000 sysadminctl[1:2] screenLock delay is 300 seconds" >&2' > "$sandbox/bin/sysadminctl"
print -r -- '#!/bin/sh
printf "%s\n" "pref(\"services.sync.prefs.sync.browser.synced\", true);" \
  "pref(\"services.sync.prefs.sync.browser.other\", true);" \
  "pref(" "  \"services.sync.prefs.sync.browser.wrapped\"," "  true" ");"
exit 2' > "$sandbox/bin/unzip"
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

# --- the live side ---
# links: ok resolves into the checkout, elsewhere points outside it, plain is a file, gone
# names a source the checkout lacks; aliases.d holds a registered link and a stray file
print -r -- ok > "$checkout/apps/ok"
cp "$checkout/apps/ok" "$checkout/apps/elsewhere"
cp "$checkout/apps/ok" "$checkout/apps/plain"
ln -s "$checkout/apps/ok" "$home/.config/ok"
ln -s /etc/hosts "$home/.config/elsewhere"
print -r -- plain > "$home/.config/plain"
ln -s "$checkout/apps/gone" "$home/.config/gone"
ln -s "$checkout/apps/ok" "$state/aliases.d/ok.zsh"
print -r -- 'alias stray=true' > "$state/aliases.d/stray.zsh"
# a generated file with its text; the declaration's second one is absent
print -r -- $'one\ntwo' > "$home/.config/generated"
# scalars: autohide, tilesize and the modifier as declared, orientation changed, mineffect unset
print -r -- 1 > "$sandbox/read/com.apple.dock/autohide"
print -r -- 45 > "$sandbox/read/com.apple.dock/tilesize"
print -r -- 0.15 > "$sandbox/read/com.apple.dock/autohide-time-modifier"
print -r -- left > "$sandbox/read/com.apple.dock/orientation"
# the handler list as defaults prints it: Safari opens https
print -r -- '(
        {
        LSHandlerPreferredVersions =         {
            LSHandlerRoleAll = "-";
        };
        LSHandlerRoleAll = "com.apple.safari";
        LSHandlerURLScheme = https;
    }
)' > "$sandbox/read/com.apple.LaunchServices/com.apple.launchservices.secure/LSHandlers"
# dictionaries: Same and List hold what is declared, Changed differs, Absent is missing
print -r -- '<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>Same</key><dict><key>s</key><string>a\b"c</string><key>r</key><real>1000</real><key>n</key><integer>5</integer><key>t</key><true/></dict>
<key>List</key><array><string>a</string><string>b</string></array>
<key>Changed</key><dict><key>n</key><integer>4</integer></dict>
</dict></plist>' > "$sandbox/plist/test.dict.plist"
# the Dock as it keeps its tiles: an app as a percent-encoded URL ending in /, a spacer, and
# a folder shown as a grid (showas 2) where a fan (1) is declared
print -r -- '<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>persistent-apps</key><array>
<dict><key>tile-data</key><dict><key>file-data</key><dict><key>_CFURLString</key><string>file:///Applications/Visual%20Studio%20Code.app/</string><key>_CFURLStringType</key><integer>15</integer></dict></dict><key>tile-type</key><string>file-tile</string></dict>
<dict><key>tile-data</key><dict/><key>tile-type</key><string>spacer-tile</string></dict>
</array>
<key>persistent-others</key><array>
<dict><key>tile-data</key><dict><key>arrangement</key><integer>2</integer><key>displayas</key><integer>0</integer><key>showas</key><integer>2</integer><key>file-data</key><dict><key>_CFURLString</key><string>file:///Users/smoke/Downloads/</string><key>_CFURLStringType</key><integer>15</integer></dict></dict><key>tile-type</key><string>directory-tile</string></dict>
</array>
</dict></plist>' > "$sandbox/plist/com.apple.dock.plist"
# hotkey 64 is off; 60 is off only as a string, which macOS reads as on; 61 and 65 are absent
print -r -- '<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict><key>AppleSymbolicHotKeys</key><dict>
<key>64</key><dict><key>enabled</key><false/></dict>
<key>60</key><dict><key>enabled</key><string>0</string></dict>
</dict></dict></plist>' > "$sandbox/plist/com.apple.symbolichotkeys.plist"

declared=$(jq -n --arg checkout "$checkout" '{
  dotfiles: {
    checkout: $checkout, profile: "none",
    links: {
      ".config/ok": "apps/ok", ".config/elsewhere": "apps/elsewhere", ".config/plain": "apps/plain",
      ".config/gone": "apps/gone", ".local/state/dotfiles/aliases.d/ok.zsh": "apps/ok"},
    apps: {
      "claude-code": {enable: false}, "lumo-code": {enable: false}, firefox: {enable: true},
      nextdns: {enable: false}, raycast: {enable: true, freeCmdSpace: true}, rex: {enable: false},
      terminal: {enable: false}},
    system: {display: true, input: true, security: true}},
  names: {ComputerName: "smoke", HostName: "smoke", LocalHostName: "smoke"},
  dns: ["127.0.0.1", "1.1.1.1"], services: ["Wi-Fi", "USB 10/100/1000 LAN"],
  etc: ["dotfiles-validate-smoke"],
  homeText: {".config/generated": "one\ntwo\n", ".config/absent": ""},
  zshenv: "", loginShell: "/bin/zsh", nixPackage: "/nix/store/smoke-nix-0",
  displaySleep: 10, currentHost: {},
  defaults: {
    dock: {
      autohide: true, tilesize: 45, "autohide-time-modifier": 0.15, orientation: "bottom", mineffect: "genie",
      "persistent-apps": [
        {"tile-data": {"file-data": {_CFURLString: "/Applications/Visual Studio Code.app", _CFURLStringType: 0}}},
        {"tile-data": {}, "tile-type": "spacer-tile"}],
      "persistent-others": [
        {"tile-data": {arrangement: 2, displayas: 0, showas: 1,
           "file-data": {_CFURLString: "file:///Users/smoke/Downloads", _CFURLStringType: 15}},
         "tile-type": "directory-tile"}]},
    bogus: {key: 1},
    CustomSystemPreferences: {},
    CustomUserPreferences: {
      "test.dict": {Same: {t: true, n: 5, r: 1000.0, s: "a\\b\"c"}, List: ["a", "b"], Changed: {n: 5}, Absent: {n: 1}},
      "org.mozilla.firefox": {Preferences: {"browser.synced": {}, "browser.wrapped": {}, "browser.local": {}}}}},
  casks: [{name: "present"}, {name: "some/tap/missing"}], brewfile: ""}')

# validate DECLARATION VAR=VALUE...: run the real validate on it, the fakes first on PATH
validate() {
  local declaration=$1
  shift
  out=$(env "$@" SANDBOX="$sandbox" PATH="$sandbox/bin:$PATH" DOTFILES_STATE="$state" \
    zsh "$DOTFILEDIR/tasks/validate.zsh" <<< "$declaration" 2>&1) || true
}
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

# --- a switch validate reads is missing from the declaration: a cross, and nothing read back ---
validate "$(jq 'del(.dotfiles.apps.rex)' <<< "$declared")" HOME="$home"
expect contract 'declaration: dotfiles\.apps\.rex\.enable is null, not boolean'
expect contract-stops '\[INFO\]' absent
# a preferences group that failed to evaluate reads as a string, not as nothing to compare
validate "$(jq '.defaults.CustomUserPreferences = "<error>" | .dotfiles.apps.firefox.enable = false' <<< "$declared")" HOME="$home"
expect contract-group 'declaration: defaults\.CustomUserPreferences is string, not object'

# --- the whole declaration ---
validate "$declared" HOME="$home"
expect link-resolves '~/\.config/ok -> apps/ok$'
expect link-elsewhere '~/\.config/elsewhere -> .*, expected apps/elsewhere'
expect link-plain-file '~/\.config/plain is not a symlink'
expect link-source-missing '~/\.config/gone -> apps/gone: the checkout has no apps/gone'
expect gate-stray 'aliases\.d/stray\.zsh: not a registered link'
expect gate-registered 'aliases\.d/ok\.zsh: not a registered link' absent
expect generated-same '~/\.config/generated holds its declared text'
expect generated-absent '~/\.config/absent does not hold its declared text'
expect etc-not-linked '/etc/dotfiles-validate-smoke is not the switch.s link'
expect name-same 'ComputerName = smoke'
expect name-differs "HostName: expected 'smoke', got 'other'"
expect dns-same 'dns: Wi-Fi asks 127\.0\.0\.1 1\.1\.1\.1$'
expect dns-service-absent 'USB 10/100/1000 LAN' absent
expect scalar-bool 'com\.apple\.dock\.autohide = 1'
expect scalar-number 'com\.apple\.dock\.autohide-time-modifier = 0\.15'
expect scalar-differs "com\.apple\.dock\.orientation: expected 'bottom', got 'left'"
expect scalar-unset "com\.apple\.dock\.mineffect: expected 'genie', got '<unset>'"
expect group-unmapped "bogus\.key: no domain mapping for nix-darwin group 'bogus'"
expect dict-same 'test\.dict\.Same matches the declaration'
expect list-same 'test\.dict\.List matches the declaration'
expect dict-changed 'test\.dict\.Changed: differs'
expect dict-absent 'test\.dict\.Absent: differs'
expect dict-not-scalar "test\.dict\.(Same|List): expected" absent
expect dock-decoded 'dock\.persistent-apps = 2 tiles'
expect dock-folder-look 'dock\.persistent-others: expected 1 tiles in order, got 1; missing: /Users/smoke/Downloads arrangement=2 displayas=0 showas=1'
expect hotkey-off 'spotlight\.cmd-space \(freed for Raycast\) disabled'
expect hotkey-off-as-string "input\.ctrl-space \(previous input source\): expected disabled, got enabled='0'"
expect cask-app-missing 'cask present: /Applications/DotfilesValidateSmoke\.app missing'
expect cask-not-installed 'cask missing: declared but not in brew info --installed'
expect screen-lock-waits 'security\.screenLock: expected immediate'
expect browser-not-firefox "firefox: the default web browser is 'com\.apple\.safari'"
expect sync-carried 'Sync now carries browser\.synced'
expect sync-wrapped 'Sync now carries browser\.wrapped'
expect sync-local 'carries browser\.local' absent
expect sync-unmanaged 'carries browser\.other' absent
expect display-sleep 'display\.sleep = 10 min on every power source'
expect agent-key-unrecorded 'no machines/smoke\.pub: this Mac.s agent keys are not recorded'

# --- three more runs: the checkout records an agent key for this machine and carries git's
# signing program. A home without the handle; then a home with it where nothing can sign; then
# one where the key signs and allowed_signers does not trust it, as before a Mac's first switch ---
mkdir -p "$checkout/machines" "$checkout/apps/git" "$home/.ssh" "$sandbox/empty-home"
print -r -- 'sk-ecdsa-sha2-nistp256@openssh.com AAAA ssh:' > "$checkout/machines/smoke.pub"
cp "$DOTFILEDIR/apps/git/sign.zsh" "$checkout/apps/git/sign.zsh"
: > "$home/.ssh/id_ecdsa_sk_rk_agent-signing"
: > "$home/.ssh/id_ecdsa_sk_rk_agent-login"
# git's config sits under an XDG_CONFIG_HOME that is not the default, so a row that reads
# the default path in place of the variable finds nothing
mkdir -p "$home/xdg/git"
print -r -- "[gpg \"ssh\"]
    program = $home/xdg/git/sign.zsh" > "$home/xdg/git/config"
validate "$declared" HOME="$sandbox/empty-home" XDG_CONFIG_HOME="$sandbox/empty-home/xdg"
expect agent-key-no-handle 'agent signing key: no handle at .*export it, or make the key'
validate "$declared" HOME="$home" XDG_CONFIG_HOME="$home/xdg"
expect agent-key-lost "agent signing key: git's signing program cannot sign as an agent with .*export the handle again"
validate "$declared" HOME="$home" XDG_CONFIG_HOME="$home/xdg" SIGN_OK=1
expect agent-key-untrusted "agent signing key: allowed_signers does not trust this Mac's key as agent@smoke; run task install"
expect agent-git-program 'git signs through .*/home/xdg/git/sign\.zsh'
expect agent-ssh-selection 'ssh offers github\.com the agent login key for an agent, and not for Josh'

(( failures == 0 )) || print -r -- "$out" | sed 's/^/      /'
exit $failures
