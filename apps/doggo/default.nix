# doggo (DNS client): the formula, and aliases.zsh: the host function, which looks records up
# with it.
{ config, lib, ... }:
{
  options.dotfiles.apps.doggo.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.doggo.enable {
    dotfiles.provided.formulae = [ "doggo" ];
    dotfiles.shell.aliases.doggo = "apps/doggo/aliases.zsh";
  };
}
