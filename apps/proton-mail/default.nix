# Proton Mail (the desktop app): the cask.
{ config, lib, ... }:
{
  options.dotfiles.apps.proton-mail.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.proton-mail.enable {
    dotfiles.provided.casks = [ "proton-mail" ];
    dotfiles.dock.proton-mail = "/Applications/Proton Mail.app";
  };
}
