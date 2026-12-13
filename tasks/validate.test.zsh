#!/usr/bin/env zsh

# =============================================================================
# tasks/validate.test.zsh -- smoke test for the shared sections of tasks/validate.zsh
#
# Purpose:      Run the real validate in the shared sandbox, against a small
#               declaration with no read-back registered. Each section is
#               asserted where it can be wrong, beside a case that is right: a
#               path missing from the declaration (the links, the registry) and
#               a group that failed to evaluate; links (one that resolves, one
#               that points elsewhere, a plain file, a source the checkout
#               lacks) and a stray file in aliases.d; a generated home file, an
#               /etc link, the three names, the DNS servers; scalars (a bool, a
#               number, a string that differs, an unset key, a group with no
#               domain) and dictionaries (one that matches with its keys in
#               another order and 1000.0 read back as 1000, a list, one that
#               differs, one that is absent); a cask whose app is missing and
#               one brew lacks. Only those lines are asserted: the rest of
#               validate runs against nothing, and its exit code is ignored.
#               Each owner's read-back has its own validate.test.zsh beside it.
# Depends on:   DOTFILEDIR env var (exported by Taskfile.yml);
#               tasks/validate-sandbox.zsh; plutil; jq.
# Side effects: creates a sandbox under mktemp -d, removed via trap.
# =============================================================================

set -euo pipefail

: "${DOTFILEDIR:?DOTFILEDIR must be set (run via task test)}"
source "${DOTFILEDIR}/tasks/validate-sandbox.zsh"
mkdir -p "$sandbox/read/com.apple.dock" "$checkout/apps" "$home/.config" "$state/aliases.d"

# --- the fakes this test reads back. brew knows one installed cask and its app; scutil names
# the Mac smoke, but for HostName; networksetup has Wi-Fi alone, asking two servers ---
fake brew '[ "$1" = info ] && exec cat "$SANDBOX/brew-info.json"; exit 1'
print -r -- '{"casks": [{"token": "present", "artifacts": [{"app": ["DotfilesValidateSmoke.app"]}]}]}' > "$sandbox/brew-info.json"
fake scutil 'case "$2" in ComputerName|LocalHostName) echo smoke ;; HostName) echo other ;; *) exit 1 ;; esac'
fake networksetup 'case "$1" in
  -listallnetworkservices) printf "%s\n" "An asterisk (*) denotes that a network service is disabled." "Wi-Fi" ;;
  -getdnsservers) [ "$2" = Wi-Fi ] && printf "%s\n" 127.0.0.1 1.1.1.1 ;;
esac'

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
# dictionaries: Same and List hold what is declared, Changed differs, Absent is missing
print -r -- '<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>Same</key><dict><key>s</key><string>a\b"c</string><key>r</key><real>1000</real><key>n</key><integer>5</integer><key>t</key><true/></dict>
<key>List</key><array><string>a</string><string>b</string></array>
<key>Changed</key><dict><key>n</key><integer>4</integer></dict>
</dict></plist>' > "$sandbox/plist/test.dict.plist"

declared=$(declaration '. * {
  dotfiles: {
    links: {
      ".config/ok": "apps/ok", ".config/elsewhere": "apps/elsewhere", ".config/plain": "apps/plain",
      ".config/gone": "apps/gone", ".local/state/dotfiles/aliases.d/ok.zsh": "apps/ok"}},
  dns: ["127.0.0.1", "1.1.1.1"], services: ["Wi-Fi", "USB 10/100/1000 LAN"],
  etc: ["dotfiles-validate-smoke"],
  homeText: {".config/generated": "one\ntwo\n", ".config/absent": ""},
  defaults: {
    dock: {
      autohide: true, tilesize: 45, "autohide-time-modifier": 0.15, orientation: "bottom", mineffect: "genie"},
    bogus: {key: 1},
    CustomUserPreferences: {
      "test.dict": {Same: {t: true, n: 5, r: 1000.0, s: "a\\b\"c"}, List: ["a", "b"], Changed: {n: 5}, Absent: {n: 1}}}},
  casks: [{name: "present"}, {name: "some/tap/missing"}]}')

# --- the base declaration passes the contract; a path validate reads that is missing from the
# declaration is a cross, and nothing is read back ---
validate "$(declaration)"
expect base 'declaration:' absent
validate "$(declaration 'del(.dotfiles.links)')"
expect contract 'declaration: dotfiles\.links is null, not object'
expect contract-stops '\[INFO\]' absent
validate "$(declaration 'del(.dotfiles.validate)')"
expect contract-registry 'declaration: dotfiles\.validate is null, not object'
# a preferences group that failed to evaluate reads as a string, not as nothing to compare
validate "$(declaration '.defaults.CustomUserPreferences = "<error>"')"
expect contract-group 'declaration: defaults\.CustomUserPreferences is string, not object'

# --- the whole declaration ---
validate "$declared"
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
expect cask-app-missing 'cask present: /Applications/DotfilesValidateSmoke\.app missing'
expect cask-not-installed 'cask missing: declared but not in brew info --installed'

finish
