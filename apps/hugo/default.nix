# Hugo (static site generator): the formula.
{ config, lib, ... }:
{
  options.dotfiles.apps.hugo.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.hugo.enable {
    dotfiles.provided.formulae = [ "hugo" ];
  };
}
