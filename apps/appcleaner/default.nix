# AppCleaner (uninstalls an app with the files it left behind): the cask.
{ config, lib, ... }:
{
  options.dotfiles.apps.appcleaner.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.appcleaner.enable {
    dotfiles.provided.casks = [ "appcleaner" ];
  };
}
