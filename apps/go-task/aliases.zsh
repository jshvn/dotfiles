#!/bin/zsh

# =============================================================================
# apps/go-task/aliases.zsh -- go-task on one key
#
# Purpose:      `t` runs task. Linked into
#               $XDG_STATE_HOME/dotfiles/aliases.d/ by the switch and sourced
#               from there by apps/zsh/.zshrc.
# Depends on:   `task` on PATH (the go-task formula).
# Side effects: defines alias `t`.
# =============================================================================

alias t='task'
