# NextDNS: a launchd daemon that runs its command line as a DNS-over-HTTPS proxy on
# 127.0.0.1:53 for one NextDNS profile: the Mac's DNS with Proton VPN on or off. The daemon runs
# as root, so its binary is nixpkgs' nextdns, in the Nix store, which root alone can write: the
# Homebrew prefix belongs to Josh's account, and whatever runs as him could replace a binary
# there. It is the one package Nix installs (docs/DECISIONS.md): its version moves with
# flake.lock, a switch that changes it reloads the daemon, and nothing puts it on the PATH. At
# boot launchd starts daemons before the Nix store volume is mounted, and it never retries a
# program it did not find. So the daemon is declared by `command`, which nix-darwin runs as
# /bin/sh waiting for the store (/bin/wait4path) and then exec'ing the proxy; launchd runs a
# serviceConfig.ProgramArguments as written, with no wait. The switch points the physical
# network services at the proxy (a service a Mac lacks is skipped).
# The daemon itself changes no service: -auto-activate sets DNS on every one, Proton's VPN
# service included, and Proton's WireGuard handshake then fails. With the VPN on, the tunnel's
# DNS wins, so Proton's custom DNS server is 127.0.0.1, set by hand once per Mac
# (docs/MACHINES.md): Proton keeps it in a sandboxed container the switch cannot write. Custom
# DNS turns NetShield off. A DNS configuration profile overrides the proxy while the VPN is off,
# so none is installed.
# The proxy is the services' only DNS server, so the system resolver asks nothing else, and a
# lookup the proxy cannot answer waits or fails: for about 5 s after a network change (the VPN
# going up or down, joining Wi-Fi, waking), a fixed probe timeout in the CLI before it reaches
# NextDNS again; at boot, until the store is mounted; and while the daemon is down, when
# `networksetup -setdnsservers <service> empty` gives a service back to DHCP until the next
# switch. With the VPN on, Proton lists its own server after the proxy. -cache-size keeps each
# answer in the proxy for its TTL, so a name it holds is answered without a round trip, also
# while NextDNS is out of reach; a change to the NextDNS profile invalidates what it holds.
# -detect-captive-portals lets the proxy use the network's own DNS while a hotel login page
# blocks DoH, as it does whenever no NextDNS server passes its probe. -report-client-info sends
# the computer name, which the switch sets from the machine file. task validate reads back that
# the daemon waits for the store and runs from it, and the path a query takes. The proxy's hold
# on port 53 breaks DNS inside Apple container VMs; apps/container/ gives containers their own
# resolvers.
# ponytail: turning the app off leaves 127.0.0.1 on those services; `networksetup
# -setdnsservers <service> empty` gives each back to DHCP.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.dotfiles.apps.nextdns;
in
{
  options.dotfiles.apps.nextdns = {
    enable = lib.mkOption { type = lib.types.bool; };
    profile = lib.mkOption {
      type = lib.types.nullOr (lib.types.strMatching "[0-9a-f]+");
      default = null;
      description = "the NextDNS profile ID, the last part of its DoH URL (https://dns.nextdns.io/<id>)";
    };
  };

  config = {
    assertions = [
      {
        assertion = cfg.enable == (cfg.profile != null);
        message = "apps.nextdns: enable and profile travel together";
      }
    ];
    dotfiles.validate.nextdns = lib.mkIf cfg.enable "apps/nextdns/validate.zsh";
    launchd.daemons.nextdns = lib.mkIf cfg.enable {
      command = lib.escapeShellArgs [
        "${pkgs.nextdns}/bin/nextdns"
        "run"
        "-listen"
        "127.0.0.1:53"
        "-profile"
        cfg.profile
        "-cache-size"
        "10MB"
        "-detect-captive-portals"
        "-report-client-info"
      ];
      serviceConfig = {
        KeepAlive = true;
        RunAtLoad = true;
      };
    };
    networking = lib.mkIf cfg.enable {
      knownNetworkServices = [
        "Wi-Fi"
        "USB 10/100/1000 LAN"
      ];
      dns = [ "127.0.0.1" ];
    };
  };
}
