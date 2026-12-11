#!/bin/zsh

# =============================================================================
# apps/zsh/functions/timezsh.zsh -- zsh startup profiler
#
# Purpose:      Run an interactive zsh four times with /usr/bin/time for an
#               average startup duration, then once with zsh/zprof loaded
#               before .zshrc for the function-level breakdown.
# Depends on:   /usr/bin/time, zsh/zprof.
# Side effects: spawns short-lived interactive zsh subshells; stdout only.
# =============================================================================

function timezsh() {    # timezsh() profiles zsh startup time (4-run average + zprof). ex: $ timezsh
    # first run shell startup 4 times with /usr/bin/time to get average time
    local shell=${1-$SHELL} i
    for i in $(seq 1 4); do /usr/bin/time "$shell" -i -c exit; done

    # now profile one start: -f skips the startup files, so zprof is loaded before the only
    # source of .zshrc (.zshenv's exports are already in the environment)
    "$shell" -f -i -c 'zmodload zsh/zprof; source "$ZDOTDIR/.zshrc"; zprof'
}