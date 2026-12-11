# whois (Homebrew's, newer than the one macOS ships): the formula, and aliases.zsh: the whois
# function, which asks RDAP first and falls back to this client. The three formulae that only
# the function calls are installed here too: rdap, libpsl (`psl`, which reduces a hostname to its
# registrable domain) and coreutils (`gtimeout`, which bounds each lookup). The function colours
# its output with grcat (apps/grc/).
{ config, lib, ... }:
{
  options.dotfiles.apps.whois.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.whois.enable {
    dotfiles.provided.formulae = [
      "whois"
      "rdap"
      "libpsl"
      "coreutils"
    ];
    dotfiles.shell.aliases.whois = "apps/whois/aliases.zsh";
  };
}
