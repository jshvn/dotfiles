# starship (the prompt): a base app, always on, because apps/zsh/theme.zsh draws the prompt with it.
# The formula, starship.toml, and the exports that point Starship at the XDG directories.
{ ... }:
{
  dotfiles.provided.formulae = [ "starship" ];
  dotfiles.links.".config/starship.toml" = "apps/starship/starship.toml";
  dotfiles.shell.env.starship = "apps/starship/env.zsh";
}
