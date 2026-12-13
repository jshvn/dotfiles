#!/usr/bin/env zsh

# =============================================================================
# apps/nextdns/validate.test.zsh -- the NextDNS read-back, against fakes
#
# Purpose:      Run the real validate in the shared sandbox with the NextDNS
#               read-back registered, on a Mac that has Wi-Fi alone, asking
#               the two declared servers, where USB LAN is declared too: Wi-Fi
#               reads back, and the service the Mac lacks is skipped. The
#               daemon and test.nextdns.io are faked as absent. Only those two
#               lines are asserted.
# Depends on:   DOTFILEDIR env var (exported by Taskfile.yml);
#               tasks/validate-sandbox.zsh; apps/nextdns/validate.zsh; jq.
# Side effects: creates a sandbox under mktemp -d, removed via trap.
# =============================================================================

set -euo pipefail

: "${DOTFILEDIR:?DOTFILEDIR must be set (run via task test)}"
source "${DOTFILEDIR}/tasks/validate-sandbox.zsh"

fake networksetup 'case "$1" in
  -listallnetworkservices) printf "%s\n" "An asterisk (*) denotes that a network service is disabled." "Wi-Fi" ;;
  -getdnsservers) [ "$2" = Wi-Fi ] && printf "%s\n" 127.0.0.1 1.1.1.1 ;;
esac'
fake launchctl 'exit 1'
fake curl 'exit 1'

validate "$(declaration '. * {
  dotfiles: {validate: {nextdns: "apps/nextdns/validate.zsh"}},
  dns: ["127.0.0.1", "1.1.1.1"], services: ["Wi-Fi", "USB 10/100/1000 LAN"]}')"
expect dns-same 'dns: Wi-Fi asks 127\.0\.0\.1 1\.1\.1\.1$'
expect dns-service-absent 'USB 10/100/1000 LAN' absent

finish
