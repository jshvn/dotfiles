# hyperfine (command-line benchmark): the formula. `task test` times the shell's cold start with it.
{ config, lib, ... }:
{
  options.dotfiles.apps.hyperfine.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.hyperfine.enable {
    dotfiles.provided.formulae = [ "hyperfine" ];
  };
}
