# Obsidian (notes): the cask.
{ config, lib, ... }:
{
  options.dotfiles.apps.obsidian.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.obsidian.enable {
    dotfiles.provided.casks = [ "obsidian" ];
    dotfiles.dock.obsidian = "/Applications/Obsidian.app";
  };
}
