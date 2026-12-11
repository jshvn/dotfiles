# shfmt (shell script formatter): the formula.
{ config, lib, ... }:
{
  options.dotfiles.apps.shfmt.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.shfmt.enable {
    dotfiles.provided.formulae = [ "shfmt" ];
  };
}
