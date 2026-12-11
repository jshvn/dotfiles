#!/bin/zsh

# =============================================================================
# apps/lumo-code/aliases.zsh -- Lumo Code in yolo mode
#
# Purpose:      Every interactive `lumo` starts in yolo permission mode: the
#               agent never asks before it edits or runs anything. Linked into
#               $XDG_STATE_HOME/dotfiles/aliases.d/ by the switch when the app
#               is on, and sourced from there by apps/zsh/.zshrc.
# Depends on:   `lumo` on PATH (apps/lumo-code/env.zsh).
# Side effects: defines alias `lumo`.
# =============================================================================

alias lumo='lumo --mode yolo'
