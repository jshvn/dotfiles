# Node.js: the formula.
{ config, lib, ... }:
{
  options.dotfiles.apps.node.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.node.enable {
    dotfiles.provided.formulae = [ "node" ];
  };
}
