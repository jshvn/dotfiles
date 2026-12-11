# bottom (`btm`, the process and system monitor): the formula.
{ config, lib, ... }:
{
  options.dotfiles.apps.bottom.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.bottom.enable {
    dotfiles.provided.formulae = [ "bottom" ];
  };
}
