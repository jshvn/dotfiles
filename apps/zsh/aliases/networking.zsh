#!/bin/zsh

# =============================================================================
# apps/zsh/aliases/networking.zsh -- networking shortcuts
#
# Purpose:      DNS cache flush, combined IPv4 + IPv6 lookup helpers
#               (highlight-piped).
# Depends on:   mDNSResponder, dscacheutil, highlight,
#               apps/zsh/functions/ipv4lookup.zsh, ipv6lookup.zsh.
# Side effects: defines aliases dnsflush, ip, ipv4, ipv6.
# =============================================================================

alias dnsflush="sudo killall -HUP mDNSResponder; sudo killall mDNSResponderHelper; sudo dscacheutil -flushcache"

alias ip="ipv4; ipv6;"
alias ipv4="ipv4lookup | highlight --syntax=bash"
alias ipv6="ipv6lookup | highlight --syntax=bash"
