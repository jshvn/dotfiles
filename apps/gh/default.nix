# gh (GitHub's command line): the formula. The login banner's GitHub lines and the git cloneall and
# tidy aliases use it.
{ config, lib, ... }:
{
  options.dotfiles.apps.gh.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.gh.enable {
    dotfiles.provided.formulae = [ "gh" ];
  };
}
