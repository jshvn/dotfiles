# Gitfox (git client): the cask.
{ config, lib, ... }:
{
  options.dotfiles.apps.gitfox.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.gitfox.enable {
    dotfiles.provided.casks = [ "gitfox" ];
    dotfiles.dock.gitfox = "/Applications/Gitfox.app";
  };
}
