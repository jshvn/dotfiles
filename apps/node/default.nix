# Node.js: the formula, and the exports that keep npm's cache and the REPL's history out of ~.
{ config, lib, ... }:
{
  options.dotfiles.apps.node.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.node.enable {
    dotfiles.provided.formulae = [ "node" ];
    dotfiles.shell.env.node = "apps/node/env.zsh";
  };
}
