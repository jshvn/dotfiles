# Proton VPN: the cask.
{ config, lib, ... }:
{
  options.dotfiles.apps.protonvpn.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.protonvpn.enable {
    dotfiles.provided.casks = [ "protonvpn" ];
  };
}
