# ShellCheck (shell script linter): the formula.
{ config, lib, ... }:
{
  options.dotfiles.apps.shellcheck.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.shellcheck.enable {
    dotfiles.provided.formulae = [ "shellcheck" ];
  };
}
