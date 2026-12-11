# Zoom: the cask.
{ config, lib, ... }:
{
  options.dotfiles.apps.zoom.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.zoom.enable {
    dotfiles.provided.casks = [ "zoom" ];
  };
}
