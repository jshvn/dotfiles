# Things 3 (to-do list): the Mac App Store app, by its name there and its id.
{ config, lib, ... }:
{
  options.dotfiles.apps.things3.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.things3.enable {
    dotfiles.provided.mas.Things3 = 904280696;
    dotfiles.dock.things3 = "/Applications/Things3.app";
  };
}
