# =============================================================================
# apps/rex/validate.zsh -- read back Rex's custom themes
#
# Purpose:      Sourced by tasks/validate.zsh while the app is on (default.nix
#               registers it). Rex's custom themes match custom-themes.json
#               beside this file.
# Depends on:   tasks/validate.zsh (check, fail, $ROOT); defaults; PlistBuddy;
#               jq; apps/rex/custom-themes.json.
# Side effects: a temp export of Rex's defaults, removed.
# =============================================================================

# one JSON list in a data key, compared as JSON. PlistBuddy, not plutil: its key paths split on
# colons, so the dots in Rex's key names are safe
rex=$(mktemp)
defaults export com.superlogical.rex "$rex" 2>/dev/null || true
if /usr/libexec/PlistBuddy -c 'Print :Workspace.customThemes' "$rex" 2>/dev/null |
     jq -e --slurpfile want "$ROOT/apps/rex/custom-themes.json" '. == $want[0]' >/dev/null 2>&1; then
  check "Rex custom themes = apps/rex/custom-themes.json"
else
  fail "Rex custom themes differ from apps/rex/custom-themes.json (quit Rex, switch, reopen it; or copy them back, apps/rex/default.nix)"
fi
rm -f "$rex"
