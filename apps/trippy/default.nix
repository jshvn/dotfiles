# trippy (`trip`, the traceroute TUI): the formula, trippy.toml, its theme, and the alias that
# makes `traceroute` run it.
{ config, lib, ... }:
{
  options.dotfiles.apps.trippy.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.trippy.enable {
    dotfiles.provided.formulae = [ "trippy" ];
    dotfiles.links.".config/trippy/trippy.toml" = "apps/trippy/trippy.toml";
    dotfiles.shell.aliases.trippy = "apps/trippy/aliases.zsh";
  };
}
