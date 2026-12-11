# Cloudflare WARP (the Zero Trust client): the cask.
{ config, lib, ... }:
{
  options.dotfiles.apps.cloudflare-warp.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.cloudflare-warp.enable {
    dotfiles.provided.casks = [ "cloudflare-warp" ];
  };
}
