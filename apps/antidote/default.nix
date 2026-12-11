# antidote (zsh plugin manager): a base app, always on, because apps/zsh/.zshrc loads the plugins
# in apps/zsh/.zsh_plugins.txt through it.
{ ... }:
{
  dotfiles.provided.formulae = [ "antidote" ];
}
