# Klack (mechanical keyboard sounds, a menu bar app): the read-back only.
# ponytail: nothing here installs Klack. The developer's own build, from tryklack.com, has no
# cask, and the App Store edition (id 6446206067) is a separate purchase, so each Mac gets the
# app by hand, once, and the app updates itself. validate.zsh, beside this file, makes
# `task validate` cross on a Mac without the app. Upgrade path, when a cask exists:
# dotfiles.provided.casks = [ "klack" ], and validate.zsh, with its registration, goes.
{ config, lib, ... }:
{
  options.dotfiles.apps.klack.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.klack.enable {
    dotfiles.validate.klack = "apps/klack/validate.zsh";
  };
}
