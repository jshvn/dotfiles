# Discord: the cask.
{ config, lib, ... }:
{
  options.dotfiles.apps.discord.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.discord.enable {
    dotfiles.provided.casks = [ "discord" ];
    dotfiles.dock.discord = "/Applications/Discord.app";
  };
}
