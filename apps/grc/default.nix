# grc (generic colouriser): a base app, always on. The formula, and aliases.zsh, which runs the
# commands grc supports (df, ping, ps and the like) through it. The whois function colours its
# output with grcat.
{ ... }:
{
  dotfiles.provided.formulae = [ "grc" ];
  dotfiles.shell.aliases.grc = "apps/grc/aliases.zsh";
}
