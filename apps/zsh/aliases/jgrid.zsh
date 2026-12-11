#!/bin/zsh

# =============================================================================
# apps/zsh/aliases/jgrid.zsh -- jgrid.net allomantic-metals ssh-jump aliases
#
# Purpose:      Define 22 ssh-jump aliases (one per allomantic metal) that
#               connect to <metal>-ssh.jgrid.net via the cloudflared
#               ProxyCommand in the profile's ssh file. Linked into
#               aliases.d by the switch when dotfiles.apps.zsh.jgrid-net is
#               true; absent otherwise.
# Depends on:   the cloudflared ProxyCommand in profiles/personal/ssh.
# Side effects: defines 22 aliases (steel, iron, ..., raysium).
# =============================================================================

METALS=(
    # standard metals
    "steel"
    "iron"
    "zinc"
    "brass"
    "pewter"
    "tin"
    "copper"
    "bronze"
    "duralumin"
    "aluminum"
    "gold"
    "electrum"
    "nicrosil"
    "chromium"
    "cadmium"
    "bendalloy"
    # God metals
    "atium"
    "malatium"
    "lerasium"
    "harmonium"
    "trellium"
    "raysium"
)

for metal in $METALS
do
    alias $metal="ssh josh@$metal-ssh.jgrid.net"
done

unset METALS metal
