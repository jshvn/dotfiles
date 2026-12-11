# git-crypt (transparent encryption of files in a git repository): the formula.
{ config, lib, ... }:
{
  options.dotfiles.apps.git-crypt.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.git-crypt.enable {
    dotfiles.provided.formulae = [ "git-crypt" ];
  };
}
