# =============================================================================
# apps/nextdns/validate.zsh -- read back the NextDNS proxy
#
# Purpose:      Sourced by tasks/validate.zsh while the app is on (default.nix
#               registers it). Each network service this Mac has asks the
#               declared DNS servers, the daemon runs, it waits for the Nix
#               store and runs its program from it, and test.nextdns.io sees
#               this Mac's queries come through it.
# Depends on:   tasks/validate.zsh (j, check, fail, warn, need); networksetup;
#               launchctl; curl; jq; the network.
# Side effects: one HTTPS request to test.nextdns.io.
# =============================================================================

need .dns array || return 0
need .services array || return 0
# the DNS servers of each network service
dns=(${(f)"$(j '.dns[]')"})
if (( ${#dns} )); then
  have_services=$(networksetup -listallnetworkservices 2>/dev/null || true)
  found=0
  for service in ${(f)"$(j '.services[]')"}; do
    # a service this Mac lacks (no such adapter) is not drift: the switch skips it too
    grep -qxF -- "$service" <<< "$have_services" || continue
    found=1
    servers=(${(f)"$(networksetup -getdnsservers "$service" 2>/dev/null || true)"})
    if [[ "${servers[*]}" == "${dns[*]}" ]]; then
      check "dns: $service asks ${dns[*]}"
    else
      fail "dns: $service asks ${servers[*]:-nothing}, expected ${dns[*]} (task install sets it)"
    fi
  done
  (( found )) || fail "dns: this Mac has none of the declared network services ($(j '.services | join(", ")'))"
fi

# The daemon is root, and root runs nothing Josh's account can write. The test answers for the
# path curl's own lookup took: Proton's custom DNS with the VPN on, the network service's DNS (or
# a configuration profile that overrides it) with it off. Its profile field is a fingerprint,
# not the ID, so the device name stands in for it.
if launchctl print system/org.nixos.nextdns 2>/dev/null | grep -q 'state = running'; then
  check "nextdns: daemon org.nixos.nextdns running"
else
  fail "nextdns: daemon org.nixos.nextdns not running (task install)"
fi
# At boot launchd starts the daemon before the Nix store volume is mounted and never retries a
# program it did not find, so the daemon is /bin/sh, which waits for the store.
if launchctl print system/org.nixos.nextdns 2>/dev/null |
  grep -q '/bin/wait4path /nix/store && exec /nix/store/[^/ ]*/bin/nextdns '; then
  check "nextdns: the daemon waits for the Nix store, then runs its program from it"
else
  fail "nextdns: the daemon is not /bin/sh waiting for the Nix store, then running its program from it: a boot leaves it stopped, or a process running as Josh can replace what root runs (task install)"
fi
host=$(j .names.LocalHostName)
seen=$(curl -fsSL --max-time 5 https://test.nextdns.io 2>/dev/null \
  | jq -r '"\(.status) \(.clientName) \(.deviceName)"' 2>/dev/null || true)
if [[ -z "$seen" ]]; then
  warn "nextdns: could not reach test.nextdns.io"
elif [[ "$seen" == "ok nextdns-cli $host" ]]; then
  check "nextdns: test.nextdns.io sees $host through the proxy"
else
  fail "nextdns: test.nextdns.io reports '$seen', not 'ok nextdns-cli $host' (just after a network change the proxy can be on the network's own DNS: run again; VPN on: Proton's custom DNS must be 127.0.0.1; VPN off: remove every DNS configuration profile; docs/MACHINES.md)"
fi
