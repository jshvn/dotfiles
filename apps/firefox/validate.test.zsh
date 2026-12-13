#!/usr/bin/env zsh

# =============================================================================
# apps/firefox/validate.test.zsh -- the Firefox read-back, against fakes
#
# Purpose:      Run the real validate in the shared sandbox with Firefox's
#               read-back registered: the Sync warning (a preference Sync
#               carries, one split across lines as in firefox.js, one it does
#               not carry, one only Sync knows), the default browser, and a
#               declaration without the policy's Preferences, which is a cross
#               before the read-back reads anything. Only those lines are
#               asserted.
# Depends on:   DOTFILEDIR env var (exported by Taskfile.yml);
#               tasks/validate-sandbox.zsh; apps/firefox/validate.zsh; jq.
# Side effects: creates a sandbox under mktemp -d, removed via trap.
# =============================================================================

set -euo pipefail

: "${DOTFILEDIR:?DOTFILEDIR must be set (run via task test)}"
source "${DOTFILEDIR}/tasks/validate-sandbox.zsh"
mkdir -p "$sandbox/read/com.apple.LaunchServices/com.apple.launchservices.secure"

# unzip prints a Sync list and exits 2, as it does on omni.ja
fake unzip 'printf "%s\n" "pref(\"services.sync.prefs.sync.browser.synced\", true);" \
  "pref(\"services.sync.prefs.sync.browser.other\", true);" \
  "pref(" "  \"services.sync.prefs.sync.browser.wrapped\"," "  true" ");"
exit 2'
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

validate "$(declaration '. * {
  dotfiles: {validate: {firefox: "apps/firefox/validate.zsh"}},
  defaults: {CustomUserPreferences: {
    "org.mozilla.firefox": {Preferences: {"browser.synced": {}, "browser.wrapped": {}, "browser.local": {}}}}}}')"
expect browser-not-firefox "firefox: the default web browser is 'com\.apple\.safari'"
expect sync-carried 'Sync now carries browser\.synced'
expect sync-wrapped 'Sync now carries browser\.wrapped'
expect sync-local 'carries browser\.local' absent
expect sync-unmanaged 'carries browser\.other' absent

# registered, with no policy Preferences in the declaration
validate "$(declaration '.dotfiles.validate.firefox = "apps/firefox/validate.zsh"')"
expect need-missing 'declaration: defaults\.CustomUserPreferences\.org\.mozilla\.firefox\.Preferences is null, not object'

finish
