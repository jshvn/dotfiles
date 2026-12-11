# whois (Homebrew's, newer than the one macOS ships): a base app, always on. The formula, and
# aliases.zsh: the whois function, which asks RDAP first and falls back to this client. The
# function also calls rdap, psl (libpsl), gtimeout (coreutils) and grcat (grc).
{ ... }:
{
  dotfiles.provided.formulae = [ "whois" ];
  dotfiles.shell.aliases.whois = "apps/whois/aliases.zsh";
}
