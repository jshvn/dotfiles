#!/usr/bin/env zsh

# =============================================================================
# system/display/validate.test.zsh -- the display read-back, against fakes
#
# Purpose:      Run the real validate in the shared sandbox with the display
#               concern's read-back registered: pmset reports display sleep 10
#               on battery and on AC, and the More Space check finds no active
#               built-in panel (exit 2), which is a warning, not drift. Only
#               those lines are asserted.
# Depends on:   DOTFILEDIR env var (exported by Taskfile.yml);
#               tasks/validate-sandbox.zsh; system/display/validate.zsh; jq.
# Side effects: creates a sandbox under mktemp -d, removed via trap.
# =============================================================================

set -euo pipefail

: "${DOTFILEDIR:?DOTFILEDIR must be set (run via task test)}"
source "${DOTFILEDIR}/tasks/validate-sandbox.zsh"

fake pmset 'printf "%s\n" "Battery Power:" " displaysleep         10" "AC Power:" " displaysleep         10"'
fake swift 'echo "no active built-in panel"; exit 2'

validate "$(declaration '.dotfiles.validate.display = "system/display/validate.zsh" | .displaySleep = 10')"
expect display-sleep 'display\.sleep = 10 min on every power source'
expect display-no-panel 'display\.builtin: not checked, no active built-in panel'

finish
