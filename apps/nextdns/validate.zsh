# =============================================================================
# apps/nextdns/validate.zsh -- read back the NextDNS proxy
#
# Purpose:      Sourced by tasks/validate.zsh while the app is on (default.nix
#               registers it). The daemon runs, its program is in the Nix
#               store, and test.nextdns.io sees this Mac's queries come
#               through it.
# Depends on:   tasks/validate.zsh (j, check, fail, warn); launchctl; curl;
#               jq; the network.
# Side effects: one HTTPS request to test.nextdns.io.
# =============================================================================

# The daemon is root, and root runs nothing Josh's account can write. The test answers for the
# path curl's own lookup took: Proton's custom DNS with the VPN on, the network service's DNS (or
# a configuration profile that overrides it) with it off. Its profile field is a fingerprint,
# not the ID, so the device name stands in for it.
if launchctl print system/org.nixos.nextdns 2>/dev/null | grep -q 'state = running'; then
  check "nextdns: daemon org.nixos.nextdns running"
else
  fail "nextdns: daemon org.nixos.nextdns not running (task install)"
fi
if launchctl print system/org.nixos.nextdns 2>/dev/null | grep -q 'program = /nix/store/'; then
  check "nextdns: the daemon's program is in the Nix store"
else
  fail "nextdns: the daemon's program is not in the Nix store, so a process running as Josh can replace what root runs (task install)"
fi
host=$(j .names.LocalHostName)
seen=$(curl -fsSL --max-time 5 https://test.nextdns.io 2>/dev/null \
  | jq -r '"\(.status) \(.clientName) \(.deviceName)"' 2>/dev/null || true)
if [[ -z "$seen" ]]; then
  warn "nextdns: could not reach test.nextdns.io"
elif [[ "$seen" == "ok nextdns-cli $host" ]]; then
  check "nextdns: test.nextdns.io sees $host through the proxy"
else
  fail "nextdns: test.nextdns.io reports '$seen', not 'ok nextdns-cli $host' (within a minute of a network change the backup can answer: run again; VPN on: Proton's custom DNS must be 127.0.0.1; VPN off: remove every DNS configuration profile; docs/MACHINES.md)"
fi
