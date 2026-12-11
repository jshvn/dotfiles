# Standard Notes: the cask.
{ config, lib, ... }:
{
  options.dotfiles.apps.standard-notes.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.standard-notes.enable {
    dotfiles.provided.casks = [ "standard-notes" ];
  };
}
