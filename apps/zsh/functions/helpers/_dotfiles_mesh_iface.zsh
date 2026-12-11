#!/bin/zsh

# =============================================================================
# apps/zsh/functions/helpers/_dotfiles_mesh_iface.zsh -- name of the Cloudflare Mesh interface
#
# Purpose:      Print the tunnel interface of the Cloudflare One Client (WARP).
#               The addresses on it are this machine's Mesh IPs, so the IP
#               lookups label them by this name. Prints nothing when the
#               client is not installed, its daemon is down or no tunnel is up.
# Depends on:   warp-cli (optional, apps/cloudflare-warp/), jq.
# Side effects: none; prints the interface name to stdout.
# =============================================================================

function _dotfiles_mesh_iface() {    # _dotfiles_mesh_iface() prints the Cloudflare Mesh tunnel interface, if one is up. ex: $ _dotfiles_mesh_iface
    (( $+commands[warp-cli] )) || return 0
    warp-cli --no-paginate --json debug network 2>/dev/null | jq -r '.tunnel_iface.name // empty' 2>/dev/null
}
