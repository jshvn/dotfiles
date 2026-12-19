#!/usr/bin/env zsh

# =============================================================================
# apps/nextdns/validate.test.zsh -- the NextDNS read-back, against fakes
#
# Purpose:      Run the real validate in the shared sandbox with the NextDNS
#               read-back registered, on a Mac that has Wi-Fi alone, asking
#               the two declared servers, where USB LAN is declared too: Wi-Fi
#               reads back, and the service the Mac lacks is skipped. The
#               daemon is faked twice: as /bin/sh waiting for the Nix store
#               before it runs the store's nextdns, which reads back, and as
#               the store's nextdns alone, which is a cross. test.nextdns.io
#               is faked as absent. Only those lines are asserted.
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
fake curl 'exit 1'
registered=$(declaration '. * {
  dotfiles: {validate: {nextdns: "apps/nextdns/validate.zsh"}},
  dns: ["127.0.0.1", "1.1.1.1"], services: ["Wi-Fi", "USB 10/100/1000 LAN"]}')

# the daemon as launchctl prints one declared with `command`
fake launchctl 'cat <<EOF
    state = running
    program = /bin/sh
    arguments = {
        /bin/sh
        -c
        /bin/wait4path /nix/store && exec /nix/store/smoke-nextdns-0/bin/nextdns run -listen 127.0.0.1:53
    }
EOF'
validate "$registered"
expect dns-same 'dns: Wi-Fi asks 127\.0\.0\.1 1\.1\.1\.1$'
expect dns-service-absent 'USB 10/100/1000 LAN' absent
expect daemon-waits 'nextdns: the daemon waits for the Nix store, then runs its program from it$'

# the store's program as the daemon's own: at boot launchd looks for it before the store is mounted
fake launchctl 'cat <<EOF
    state = running
    program = /nix/store/smoke-nextdns-0/bin/nextdns
    arguments = {
        /nix/store/smoke-nextdns-0/bin/nextdns
        run
        -listen
        127.0.0.1:53
    }
EOF'
validate "$registered"
expect daemon-does-not-wait 'nextdns: the daemon is not /bin/sh waiting for the Nix store'

finish
