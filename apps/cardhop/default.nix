# Cardhop (contacts): the cask.
{ config, lib, ... }:
{
  options.dotfiles.apps.cardhop.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.cardhop.enable {
    dotfiles.provided.casks = [ "cardhop" ];
  };
}
