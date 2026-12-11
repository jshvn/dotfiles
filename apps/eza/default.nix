# eza (ls replacement): the formula, its theme, the EZA_CONFIG_DIR export that points eza at the
# theme, and the alias that makes `ls` run it.
{ config, lib, ... }:
{
  options.dotfiles.apps.eza.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.eza.enable {
    dotfiles.provided.formulae = [ "eza" ];
    dotfiles.links.".config/eza/theme.yaml" = "apps/eza/theme.yaml";
    dotfiles.shell.aliases.eza = "apps/eza/aliases.zsh";
    dotfiles.shell.env.eza = "apps/eza/env.zsh";
  };
}
