#!/bin/zsh

# =============================================================================
# apps/eza/aliases.zsh -- ls through eza
#
# Purpose:      `ls` runs eza with ISO timestamps. `ll` and `lastinstalled`
#               (apps/zsh/aliases/general.zsh) expand through it.
# Depends on:   eza.
# Side effects: defines alias ls.
# =============================================================================

alias ls='eza --time-style long-iso'
