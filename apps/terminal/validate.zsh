# =============================================================================
# apps/terminal/validate.zsh -- read back Terminal's Clear Dark profile
#
# Purpose:      Sourced by tasks/validate.zsh while the app is on (default.nix
#               registers it). Terminal's Clear Dark profile matches
#               clear-dark.terminal beside this file.
# Depends on:   tasks/validate.zsh (check, fail, $ROOT); defaults; plutil;
#               apps/terminal/clear-dark.terminal.
# Side effects: a temp export of Terminal's defaults, removed.
# =============================================================================

# written with -dict-add, compared whole: a font or colour changed in Terminal since the switch
# shows here until it is copied back
terminal=$(mktemp)
defaults export com.apple.Terminal "$terminal" 2>/dev/null || true
if cmp -s <(plutil -convert xml1 -o - "$ROOT/apps/terminal/clear-dark.terminal") \
          <(plutil -extract 'Window Settings.Clear Dark' xml1 -o - "$terminal" 2>/dev/null); then
  check "Terminal profile Clear Dark = apps/terminal/clear-dark.terminal"
else
  fail "Terminal profile Clear Dark differs from apps/terminal/clear-dark.terminal (switch, then quit and reopen Terminal; or copy it back, apps/terminal/default.nix)"
fi
rm -f "$terminal"
