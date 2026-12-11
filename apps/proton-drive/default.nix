# Proton Drive: the cask.
{ config, lib, ... }:
{
  options.dotfiles.apps.proton-drive.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.proton-drive.enable {
    dotfiles.provided.casks = [ "proton-drive" ];
  };
}
