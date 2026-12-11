# duf (df replacement): the formula.
{ config, lib, ... }:
{
  options.dotfiles.apps.duf.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.duf.enable {
    dotfiles.provided.formulae = [ "duf" ];
  };
}
