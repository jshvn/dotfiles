# trippy (`trip`, the traceroute TUI): a base app, always on, because
# apps/zsh/aliases/networking.zsh aliases traceroute to it. The formula, and trippy.toml, its theme.
{ ... }:
{
  dotfiles.provided.formulae = [ "trippy" ];
  dotfiles.links.".config/trippy/trippy.toml" = "apps/trippy/trippy.toml";
}
