# Microsoft Word: the cask.
{ config, lib, ... }:
{
  options.dotfiles.apps.microsoft-word.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.microsoft-word.enable {
    dotfiles.provided.casks = [ "microsoft-word" ];
  };
}
