# =============================================================================
# apps/firefox/validate.zsh -- read back Firefox's policy against Sync, and the browser
#
# Purpose:      Sourced by tasks/validate.zsh while the app is on (default.nix
#               registers it). Warns for each policy preference that Firefox
#               Sync now carries, from the installed app's own list, and
#               checks that Firefox is the default web browser, a setting
#               made by hand (docs/MACHINES.md).
# Depends on:   tasks/validate.zsh (j, check, fail, warn, need); unzip; grep;
#               defaults; awk; the installed /Applications/Firefox.app.
# Side effects: none.
# =============================================================================

need '.defaults.CustomUserPreferences."org.mozilla.firefox".Preferences' object || return 0
# The policy holds only what Firefox Sync does not carry: a preference that joins Sync's list, a
# services.sync.prefs.sync.<pref> default in the installed app, is a warning to remove it. unzip
# exits 2 on omni.ja's layout but extracts the files, so only its output counts
ff=/Applications/Firefox.app/Contents/Resources
synced=(${${(f)"$({ unzip -p "$ff/browser/omni.ja" 'defaults/preferences/*.js'; unzip -p "$ff/omni.ja" greprefs.js; } \
  2>/dev/null | grep -o 'services\.sync\.prefs\.sync\.[^"]*' || true)"}#services.sync.prefs.sync.})
managed=(${(f)"$(j '.defaults.CustomUserPreferences."org.mozilla.firefox".Preferences | keys[]')"})
now=(${managed:*synced})
if (( ! ${#synced} )); then
  warn "firefox: could not read Firefox Sync's preference list from /Applications/Firefox.app"
elif (( ${#now} )); then
  for pref in $now; do
    warn "firefox: Firefox Sync now carries $pref; remove it from apps/firefox/default.nix"
  done
else
  check "firefox: Sync carries none of the ${#managed} policy preferences (it carries ${#synced})"
fi
# set by hand, once per Mac (docs/MACHINES.md).
# ponytail: read from defaults' text form of the handler list, where a dictionary's keys
# print in order, so each handler's line comes before its scheme's. A scheme without a
# handler of its own would take the one before it; plutil cannot convert the list (it holds
# dates), so the upgrade is an NSWorkspace call from Swift.
browser=$(defaults read com.apple.LaunchServices/com.apple.launchservices.secure LSHandlers 2>/dev/null |
  awk '/LSHandlerRoleAll/ { role = $3 } /LSHandlerURLScheme = https;/ { print role; exit }' | tr -d '";' || true)
if [[ "$browser" == org.mozilla.firefox ]]; then
  check "firefox: the default web browser"
else
  fail "firefox: the default web browser is '${browser:-<unset>}' (System Settings > Desktop & Dock > Default web browser)"
fi
