# rdap (RDAP client): a base app, always on, because the whois function queries registries with it.
{ ... }:
{
  dotfiles.provided.formulae = [ "rdap" ];
}
