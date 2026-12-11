# Ruff (Python linter and formatter): the formula.
{ config, lib, ... }:
{
  options.dotfiles.apps.ruff.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.ruff.enable {
    dotfiles.provided.formulae = [ "ruff" ];
  };
}
