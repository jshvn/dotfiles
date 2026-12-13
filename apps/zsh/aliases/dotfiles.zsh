#!/bin/zsh

# =============================================================================
# apps/zsh/aliases/dotfiles.zsh -- dotfiles-related aliases
#
# Purpose:      `update` shortcut: task install, which fast-forwards the
#               checkout and switches; the switch refreshes the plugin bundles.
#               `task -d "$DOTFILEDIR"` so `update` works from any CWD.
# Depends on:   $DOTFILEDIR (exported by apps/zsh/.zshrc).
# Side effects: defines alias `update`.
# =============================================================================

alias update='task -d "$DOTFILEDIR" install'
