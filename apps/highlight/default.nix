# highlight (syntax highlighter): a base app, always on, because the aliases and functions in shell/
# and the git aliases colour their output with it.
{ ... }:
{
  dotfiles.provided.formulae = [ "highlight" ];
}
