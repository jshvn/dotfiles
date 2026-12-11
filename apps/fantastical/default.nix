# Fantastical (calendar): the cask.
{ config, lib, ... }:
{
  options.dotfiles.apps.fantastical.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.fantastical.enable {
    dotfiles.provided.casks = [ "fantastical" ];
    dotfiles.dock.fantastical = "/Applications/Fantastical.app";
  };
}
