#!/bin/zsh

# =============================================================================
# apps/claude-code/aliases.zsh -- Claude Code on one key
#
# Purpose:      `c` starts Claude Code. Linked into
#               $XDG_STATE_HOME/dotfiles/aliases.d/ by the switch when the app
#               is on, and sourced from there by apps/zsh/.zshrc.
# Depends on:   `claude` on PATH (the claude-code cask).
# Side effects: defines alias `c`.
# =============================================================================

alias c='claude'
