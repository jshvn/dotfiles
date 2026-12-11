# coreutils (the GNU tools, g-prefixed): a base app, always on, because the whois function bounds
# each lookup with gtimeout.
{ ... }:
{
  dotfiles.provided.formulae = [ "coreutils" ];
}
