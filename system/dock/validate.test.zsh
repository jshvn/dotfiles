#!/usr/bin/env zsh

# =============================================================================
# system/dock/validate.test.zsh -- the Dock read-back, against fakes
#
# Purpose:      Run the real validate in the shared sandbox with the Dock
#               concern's read-back registered, on tile lists as the Dock
#               keeps them: an app as a percent-encoded URL and a spacer,
#               which match the declaration, and a folder shown another way,
#               which does not. Only those lines are asserted.
# Depends on:   DOTFILEDIR env var (exported by Taskfile.yml);
#               tasks/validate-sandbox.zsh; system/dock/validate.zsh; jq.
# Side effects: creates a sandbox under mktemp -d, removed via trap.
# =============================================================================

set -euo pipefail

: "${DOTFILEDIR:?DOTFILEDIR must be set (run via task test)}"
source "${DOTFILEDIR}/tasks/validate-sandbox.zsh"

# an app as a percent-encoded URL ending in /, a spacer, and a folder shown as a grid (showas 2)
# where a fan (1) is declared
print -r -- '<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>persistent-apps</key><array>
<dict><key>tile-data</key><dict><key>file-data</key><dict><key>_CFURLString</key><string>file:///Applications/Visual%20Studio%20Code.app/</string><key>_CFURLStringType</key><integer>15</integer></dict></dict><key>tile-type</key><string>file-tile</string></dict>
<dict><key>tile-data</key><dict/><key>tile-type</key><string>spacer-tile</string></dict>
</array>
<key>persistent-others</key><array>
<dict><key>tile-data</key><dict><key>arrangement</key><integer>2</integer><key>displayas</key><integer>0</integer><key>showas</key><integer>2</integer><key>file-data</key><dict><key>_CFURLString</key><string>file:///Users/smoke/Downloads/</string><key>_CFURLStringType</key><integer>15</integer></dict></dict><key>tile-type</key><string>directory-tile</string></dict>
</array>
</dict></plist>' > "$sandbox/plist/com.apple.dock.plist"

validate "$(declaration '. * {
  dotfiles: {validate: {dock: "system/dock/validate.zsh"}},
  defaults: {dock: {
    "persistent-apps": [
      {"tile-data": {"file-data": {_CFURLString: "/Applications/Visual Studio Code.app", _CFURLStringType: 0}}},
      {"tile-data": {}, "tile-type": "spacer-tile"}],
    "persistent-others": [
      {"tile-data": {arrangement: 2, displayas: 0, showas: 1,
         "file-data": {_CFURLString: "file:///Users/smoke/Downloads", _CFURLStringType: 15}},
       "tile-type": "directory-tile"}]}}}')"
expect dock-decoded 'dock\.persistent-apps = 2 tiles'
expect dock-folder-look 'dock\.persistent-others: expected 1 tiles in order, got 1; missing: /Users/smoke/Downloads arrangement=2 displayas=0 showas=1'

finish
