# mas (the Mac App Store command line): a base app, always on, because brew bundle lists and
# installs App Store apps through it.
{ ... }:
{
  dotfiles.provided.formulae = [ "mas" ];
}
