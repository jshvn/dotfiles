# uv (Python package and project manager): the formula.
{ config, lib, ... }:
{
  options.dotfiles.apps.uv.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.uv.enable {
    dotfiles.provided.formulae = [ "uv" ];
  };
}
