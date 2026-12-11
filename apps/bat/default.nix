# bat (cat with syntax highlighting): the formula.
{ config, lib, ... }:
{
  options.dotfiles.apps.bat.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.bat.enable {
    dotfiles.provided.formulae = [ "bat" ];
  };
}
