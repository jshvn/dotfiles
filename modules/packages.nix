# The install registry: what the apps install, handed to Homebrew. Everything is Homebrew,
# rolling. Taps are derived from tap-qualified names, never listed.
{ config, lib, ... }:
let
  cfg = config.dotfiles.provided;
  names = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [ ];
  };
  formulae = lib.unique cfg.formulae;
  tapOf = n: lib.concatStringsSep "/" (lib.take 2 (lib.splitString "/" n));
in
{
  options.dotfiles.provided = {
    formulae = names;
    casks = names;
    mas = lib.mkOption {
      type = lib.types.attrsOf lib.types.int;
      default = { };
      description = "App Store name -> id";
    };
  };

  config = {
    homebrew.brews = formulae;
    homebrew.casks = lib.unique cfg.casks;
    homebrew.masApps = cfg.mas;
    homebrew.taps = lib.unique (map tapOf (builtins.filter (lib.hasInfix "/") formulae));
  };
}
