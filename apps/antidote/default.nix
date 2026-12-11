# antidote (zsh plugin manager): a base app, always on, because shell/.zshrc loads the plugins
# in shell/.zsh_plugins.txt through it.
{ ... }:
{
  dotfiles.provided.formulae = [ "antidote" ];
}
