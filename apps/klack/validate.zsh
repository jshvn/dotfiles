# =============================================================================
# apps/klack/validate.zsh -- read back the Klack app and its signature
#
# Purpose:      Sourced by tasks/validate.zsh while the app is on (default.nix
#               registers it). The app put in /Applications by hand is there
#               and signed by its developer, Henrik Ruscon.
# Depends on:   tasks/validate.zsh (check, fail); codesign.
# Side effects: none.
# =============================================================================

klack=/Applications/Klack.app
if [[ ! -d "$klack" ]]; then
  fail "$klack missing (download it from the link in Klack's email, or https://tryklack.com)"
elif codesign --verify --strict -R='anchor apple generic and certificate leaf[subject.OU] = "287NUTSP69"' "$klack" 2>/dev/null; then
  check "$klack is signed by Henrik Ruscon"
else
  fail "$klack is not signed by Henrik Ruscon's Developer ID (287NUTSP69)"
fi
