# Go (the toolchain): the formula.
{ config, lib, ... }:
{
  options.dotfiles.apps.go.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.go.enable {
    dotfiles.provided.formulae = [ "go" ];
  };
}
