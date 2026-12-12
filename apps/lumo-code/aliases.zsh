#!/bin/zsh

# =============================================================================
# apps/lumo-code/aliases.zsh -- Lumo Code in yolo mode, marked as an agent
#
# Purpose:      Every interactive `lumo` starts in yolo permission mode: the
#               agent never asks before it edits or runs anything. It also
#               starts with AI_AGENT set, which Lumo does not set itself: the
#               commands it runs inherit it, so their git and ssh use the Mac's
#               agent keys (apps/git/sign.zsh, apps/ssh/config). Linked into
#               $XDG_STATE_HOME/dotfiles/aliases.d/ by the switch when the app
#               is on, and sourced from there by apps/zsh/.zshrc.
# Depends on:   `lumo` on PATH (apps/lumo-code/env.zsh).
# Side effects: defines alias `lumo`.
# =============================================================================

alias lumo='AI_AGENT=lumo lumo --mode yolo'
