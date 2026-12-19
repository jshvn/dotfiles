#!/bin/zsh

# =============================================================================
# apps/zsh/functions/remote.zsh -- keep the Mac reachable while away
#
# Purpose:      `remote on` keeps the Mac awake while it is on the power
#               adapter, so a remote session (Rex, ssh) stays reachable. On
#               battery the Mac sleeps as usual. `remote off` ends it, and
#               `remote` alone prints the state. The display still sleeps and
#               the screen still locks; neither stops a remote session.
# Depends on:   launchctl, caffeinate, pmset.
# Side effects: submits or removes the launchd job dotfiles.remote, which
#               runs `caffeinate -s` in the login session until `remote off`,
#               a logout or a restart.
# =============================================================================

# ponytail: a closed lid with no external display still puts the Mac to sleep;
# a sleep assertion does not stop lid-close sleep. `pmset disablesleep` is the
# upgrade path: it needs root, and it also holds on battery.
function remote() {    # remote() keeps the Mac awake on the power adapter for remote sessions. ex: $ remote on
    local label=dotfiles.remote
    case "${1:-}" in
        on)  launchctl submit -l "$label" -- /usr/bin/caffeinate -s ;;
        off) launchctl remove "$label" 2>/dev/null ;;
        "")  ;;
        *)   echo "usage: remote [on|off]" >&2; return 2 ;;
    esac
    if ! launchctl list "$label" &>/dev/null; then
        echo "remote: off"
    elif [[ "$(pmset -g ps)" == *"'AC Power'"* ]]; then
        echo "remote: on, awake while on the power adapter with the lid open"
    else
        echo "remote: on, but on battery now: the Mac sleeps as usual"
    fi
}
