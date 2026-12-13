#!/usr/bin/env zsh

# =============================================================================
# apps/raycast/validate.test.zsh -- the Raycast read-back, against fakes
#
# Purpose:      Run the real validate in the shared sandbox with Raycast's
#               read-back registered, on a hotkey table where Spotlight's
#               Cmd+Space (hotkey 64) is off. Only that line is asserted.
# Depends on:   DOTFILEDIR env var (exported by Taskfile.yml);
#               tasks/validate-sandbox.zsh; apps/raycast/validate.zsh; jq.
# Side effects: creates a sandbox under mktemp -d, removed via trap.
# =============================================================================

set -euo pipefail

: "${DOTFILEDIR:?DOTFILEDIR must be set (run via task test)}"
source "${DOTFILEDIR}/tasks/validate-sandbox.zsh"

print -r -- '<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict><key>AppleSymbolicHotKeys</key><dict>
<key>64</key><dict><key>enabled</key><false/></dict>
</dict></dict></plist>' > "$sandbox/plist/com.apple.symbolichotkeys.plist"

validate "$(declaration '.dotfiles.validate.raycast = "apps/raycast/validate.zsh"')"
expect hotkey-off 'spotlight\.cmd-space \(freed for Raycast\) disabled'

finish
