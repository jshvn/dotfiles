# Zed (editor): the cask.
{ config, lib, ... }:
{
  options.dotfiles.apps.zed.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.zed.enable {
    dotfiles.provided.casks = [ "zed" ];
  };
}
