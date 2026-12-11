# Cloudflare WARP (the Zero Trust client): the cask. The `ip` lookups in apps/zsh/ ask its
# warp-cli for the tunnel interface and label the addresses on it as the Mesh IPs.
{ config, lib, ... }:
{
  options.dotfiles.apps.cloudflare-warp.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.cloudflare-warp.enable {
    dotfiles.provided.casks = [ "cloudflare-warp" ];
  };
}
