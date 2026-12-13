#!/usr/bin/env zsh

# =============================================================================
# system/input/validate.test.zsh -- the input read-back, against fakes
#
# Purpose:      Run the real validate in the shared sandbox with the input
#               concern's read-back registered, on a hotkey table where ^Space
#               (hotkey 60) is off only as a string, which macOS reads as on.
#               Only that line is asserted.
# Depends on:   DOTFILEDIR env var (exported by Taskfile.yml);
#               tasks/validate-sandbox.zsh; system/input/validate.zsh; jq.
# Side effects: creates a sandbox under mktemp -d, removed via trap.
# =============================================================================

set -euo pipefail

: "${DOTFILEDIR:?DOTFILEDIR must be set (run via task test)}"
source "${DOTFILEDIR}/tasks/validate-sandbox.zsh"

# 60 is off only as a string; 61 and 65 are absent
print -r -- '<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict><key>AppleSymbolicHotKeys</key><dict>
<key>60</key><dict><key>enabled</key><string>0</string></dict>
</dict></dict></plist>' > "$sandbox/plist/com.apple.symbolichotkeys.plist"

validate "$(declaration '.dotfiles.validate.input = "system/input/validate.zsh"')"
expect hotkey-off-as-string "input\.ctrl-space \(previous input source\): expected disabled, got enabled='0'"

finish
