# 1Password CLI (`op`): the cask.
{ config, lib, ... }:
{
  options.dotfiles.apps."1password-cli".enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps."1password-cli".enable {
    dotfiles.provided.casks = [ "1password-cli" ];
  };
}
