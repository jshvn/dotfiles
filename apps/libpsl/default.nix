# libpsl (the Public Suffix List, as `psl`): a base app, always on, because the whois function
# reduces a hostname to its registrable domain with it.
{ ... }:
{
  dotfiles.provided.formulae = [ "libpsl" ];
}
