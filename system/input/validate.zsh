# =============================================================================
# system/input/validate.zsh -- read back the input-source and Finder-search hotkeys
#
# Purpose:      Sourced by tasks/validate.zsh while the concern is on
#               (default.nix registers it). Symbolic hotkeys 60 and 61 (switch
#               input source) and 65 (Finder search window) are off.
# Depends on:   tasks/validate.zsh (hotkey_off).
# Side effects: none (hotkey_off's export is validate's temp file).
# =============================================================================

hotkey_off 60 "input.ctrl-space (previous input source)"
hotkey_off 61 "input.ctrl-opt-space (next input source)"
hotkey_off 65 "finder.cmd-opt-space (search window)"
