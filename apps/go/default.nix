# Go (the toolchain): the formula, and the GOPATH export that keeps its workspace out of ~/go.
{ config, lib, ... }:
{
  options.dotfiles.apps.go.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.go.enable {
    dotfiles.provided.formulae = [ "go" ];
    dotfiles.shell.env.go = "apps/go/env.zsh";
  };
}
