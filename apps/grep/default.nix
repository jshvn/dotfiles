# GNU grep (`ggrep`): a base app, always on, because tasks/lint.zsh and tasks/audit-trust.zsh match
# with it.
{ ... }:
{
  dotfiles.provided.formulae = [ "grep" ];
}
