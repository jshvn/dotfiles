# Lumo (Proton's AI assistant, the desktop app): the cask. apps/lumo-code/ is its command line.
{ config, lib, ... }:
{
  options.dotfiles.apps.lumo.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.lumo.enable {
    dotfiles.provided.casks = [ "lumo" ];
    dotfiles.dock.lumo = "/Applications/Lumo.app";
  };
}
