# fd (find replacement): the formula.
{ config, lib, ... }:
{
  options.dotfiles.apps.fd.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.fd.enable {
    dotfiles.provided.formulae = [ "fd" ];
  };
}
