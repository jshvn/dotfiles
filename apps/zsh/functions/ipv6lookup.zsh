#!/bin/zsh

# =============================================================================
# apps/zsh/functions/ipv6lookup.zsh -- local and public IPv6 enumeration
#
# Purpose:      List every non-link-local IPv6 address bound to a local
#               interface, the Cloudflare Mesh address labelled as such,
#               plus the public IPv6 as seen by the first responsive
#               provider in a small ordered list.
# Depends on:   ifconfig, curl, awk, grep, _dotfiles_mesh_iface.
# Side effects: outbound HTTPS requests to ip-lookup providers; stdout only.
# =============================================================================

function ipv6lookup() {    # ipv6lookup() lists local and public IPv6 addresses. ex: $ ipv6lookup
    # list of public ipv6 providers to query (tried in order).
    local public_ipv6_providers=(
        "https://ip.me"
        "https://ifconfig.co"
        "https://icanhazip.com"
        "https://ident.me"
    )
    
	# macOS / BSD: parse inet6 lines, skip link-local (fe80) and localhost; the
	# Cloudflare Mesh interface prints as "Mesh IPv6" in place of its utun name
	ifconfig | awk -v mesh="$(_dotfiles_mesh_iface)" '/^[^[:space:]]+:/ { iface=$1; sub(/:$/,"",iface) } $1=="inet6" { addr=$2; sub(/%.*/,"",addr); if (addr!~"^fe80" && addr!="::1") print (iface==mesh ? "Mesh IPv6" : iface)": "addr }'

	# Public ipv6 address (try a list of providers that support ipv6) with short timeout
	local public_ipv6
	# iterate through configured providers until one returns a non-empty response
	for url in "${public_ipv6_providers[@]}"; do
		# --fail makes curl exit non-zero on HTTP errors; silence progress and limit time
		public_ipv6=$(curl -6 --silent --show-error --fail --max-time 3 "$url" 2>/dev/null) || public_ipv6=
		if [[ -n "$public_ipv6" ]]; then
			# normalize whitespace/newlines
			public_ipv6="${public_ipv6//[$'\r\n']/ }"
			break
		fi
	done
	if [[ -n "$public_ipv6" ]] && printf '%s' "$public_ipv6" | grep -Eq '^[0-9A-Fa-f:]+$' && [[ "$public_ipv6" == *:* ]]; then
		echo "Public IPv6: $public_ipv6"
	else
		echo "Public IPv6: (unavailable)"
	fi
}
