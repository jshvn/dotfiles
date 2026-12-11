# jq (JSON processor): a base app, always on, because every read task pipes the evaluation
# through it.
{ ... }:
{
  dotfiles.provided.formulae = [ "jq" ];
}
