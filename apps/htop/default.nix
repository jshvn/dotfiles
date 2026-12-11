# htop (process viewer): the formula.
{ config, lib, ... }:
{
  options.dotfiles.apps.htop.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.htop.enable {
    dotfiles.provided.formulae = [ "htop" ];
  };
}
