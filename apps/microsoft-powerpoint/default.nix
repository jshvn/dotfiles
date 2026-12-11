# Microsoft PowerPoint: the cask.
{ config, lib, ... }:
{
  options.dotfiles.apps.microsoft-powerpoint.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.microsoft-powerpoint.enable {
    dotfiles.provided.casks = [ "microsoft-powerpoint" ];
  };
}
