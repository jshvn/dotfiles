# doggo (DNS client): a base app, always on. The formula, and aliases.zsh: the host function,
# which looks records up with it.
{ ... }:
{
  dotfiles.provided.formulae = [ "doggo" ];
  dotfiles.shell.aliases.doggo = "apps/doggo/aliases.zsh";
}
