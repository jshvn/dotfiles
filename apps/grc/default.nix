# grc (generic colouriser): a base app, always on, because shell/theme.zsh runs the commands it
# supports through it, and the whois function colours its output with grcat.
{ ... }:
{
  dotfiles.provided.formulae = [ "grc" ];
}
