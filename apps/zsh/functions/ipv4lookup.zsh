#!/bin/zsh

# =============================================================================
# apps/zsh/functions/ipv4lookup.zsh -- local and public IPv4 enumeration
#
# Purpose:      List every non-loopback IPv4 address bound to a local
#               interface, the Cloudflare Mesh address labelled as such,
#               plus the public IPv4 as seen by the first responsive
#               provider in a small ordered list.
# Depends on:   ifconfig, curl, awk, _dotfiles_mesh_iface.
# Side effects: outbound HTTPS requests to ip-lookup providers; stdout only.
# =============================================================================

function ipv4lookup() {    # ipv4lookup() lists local and public IPv4 addresses. ex: $ ipv4lookup
    # list of public ipv4 providers to query (tried in order).
    local public_ipv4_providers=(
        "https://ip.me"
        "https://simpip.com"
        "https://ifconfig.co"
        "https://icanhazip.com"
    )

	# macOS / BSD: parse ifconfig output, skip loopback; the Cloudflare Mesh
	# interface prints as "Mesh IPv4" in place of its utun name
	ifconfig | awk -v mesh="$(_dotfiles_mesh_iface)" '/^[^[:space:]]+:/ { iface=$1; sub(/:$/,"",iface) } $1=="inet" && $2!="127.0.0.1" { print (iface==mesh ? "Mesh IPv4" : iface)": "$2 }'

	# Public ipv4 address (try a couple of providers, short timeout)
	local public_ipv4
	# iterate through configured providers until one returns a non-empty response
	for url in "${public_ipv4_providers[@]}"; do
		# --fail makes curl exit non-zero on HTTP errors; silence progress and limit time
		public_ipv4=$(curl -4 --silent --show-error --fail --max-time 3 "$url" 2>/dev/null) || public_ipv4=
		if [[ -n "$public_ipv4" ]]; then
			# normalize whitespace/newlines
			public_ipv4="${public_ipv4//[$'\r\n']/ }"
			break
		fi
	done
	if [[ -n "$public_ipv4" ]]; then
		echo "Public IPv4: $public_ipv4"
	else
		echo "Public IPv4: (unavailable)"
	fi
}