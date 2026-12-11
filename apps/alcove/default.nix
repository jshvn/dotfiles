# Alcove (a Dynamic Island for the MacBook notch): the cask.
{ config, lib, ... }:
{
  options.dotfiles.apps.alcove.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.alcove.enable {
    dotfiles.provided.casks = [ "alcove" ];
  };
}
