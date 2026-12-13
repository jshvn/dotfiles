# =============================================================================
# apps/raycast/validate.zsh -- read back Spotlight's Cmd+Space, freed for Raycast
#
# Purpose:      Sourced by tasks/validate.zsh while the app is on and
#               freeCmdSpace is set (default.nix registers it). Symbolic
#               hotkey 64 is off.
# Depends on:   tasks/validate.zsh (hotkey_off).
# Side effects: none (hotkey_off's export is validate's temp file).
# =============================================================================

hotkey_off 64 "spotlight.cmd-space (freed for Raycast)"
