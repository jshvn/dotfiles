# Microsoft Excel: the cask.
{ config, lib, ... }:
{
  options.dotfiles.apps.microsoft-excel.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.microsoft-excel.enable {
    dotfiles.provided.casks = [ "microsoft-excel" ];
  };
}
