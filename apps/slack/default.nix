# Slack: the cask.
{ config, lib, ... }:
{
  options.dotfiles.apps.slack.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.slack.enable {
    dotfiles.provided.casks = [ "slack" ];
  };
}
