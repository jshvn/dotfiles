#!/bin/zsh

# =============================================================================
# apps/trippy/aliases.zsh -- traceroute through trippy
#
# Purpose:      `traceroute` runs trip in unprivileged mode, so it needs no
#               sudo.
# Depends on:   trip (trippy).
# Side effects: defines alias traceroute.
# =============================================================================

alias traceroute='trip -u'
