# =============================================================================
# apps/lumo-code/validate.zsh -- read back the lumo binary and its signature
#
# Purpose:      Sourced by tasks/validate.zsh while the app is on (default.nix
#               registers it). The binary Proton's installer puts in
#               ~/.local/bin is there and signed by Proton AG.
# Depends on:   tasks/validate.zsh (check, fail); codesign.
# Side effects: none.
# =============================================================================

lumo="$HOME/.local/bin/lumo"
if [[ ! -x "$lumo" ]]; then
  fail "$lumo missing (run Proton's installer: https://developer.proton.me/lumo-code/guides/get-started)"
elif codesign --verify --strict -R='anchor apple generic and certificate leaf[subject.OU] = "2SB5Z68H26"' "$lumo" 2>/dev/null; then
  check "$lumo is signed by Proton AG"
else
  fail "$lumo is not signed by Proton AG's Developer ID (2SB5Z68H26)"
fi
