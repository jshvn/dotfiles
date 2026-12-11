# whois (Homebrew's, newer than the one macOS ships): a base app, always on, because the whois
# function runs it.
{ ... }:
{
  dotfiles.provided.formulae = [ "whois" ];
}
