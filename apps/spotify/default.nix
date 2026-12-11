# Spotify: the cask.
{ config, lib, ... }:
{
  options.dotfiles.apps.spotify.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.spotify.enable {
    dotfiles.provided.casks = [ "spotify" ];
    dotfiles.dock.spotify = "/Applications/Spotify.app";
  };
}
