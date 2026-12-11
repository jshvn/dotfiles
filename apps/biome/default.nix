# Biome (formatter and linter for JSON, JavaScript and TypeScript): the formula.
{ config, lib, ... }:
{
  options.dotfiles.apps.biome.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.biome.enable {
    dotfiles.provided.formulae = [ "biome" ];
  };
}
