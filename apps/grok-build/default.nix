# Grok Build (the `grok` CLI): the cask. GROK_HOME lives in apps/zsh/.zshenv, beside
# CLAUDE_CONFIG_DIR, because Grok is started outside a login shell too. The jshvn/ai
# checkout that configures it is apps/claude-code.
{ config, lib, ... }:
{
  options.dotfiles.apps.grok-build.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.grok-build.enable {
    dotfiles.provided.casks = [ "grok-build" ];
    dotfiles.validate.grok-build = "apps/grok-build/validate.zsh";
  };
}
