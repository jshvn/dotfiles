# zsh: a base app, always on, because it is the login shell, which this file sets. Homebrew's
# zsh, with the startup files, theme, functions, aliases and login banner beside this file.
# nix-darwin's zsh and bash wiring stays off (Apple's /etc/zshrc, /etc/zprofile and /etc/bashrc
# untouched); the one startup file declared is /etc/zshenv: ZDOTDIR, and HOMEBREW_PREFIX for
# every zsh, including the ones that never read .zprofile (an ssh ProxyCommand). validate.zsh
# reads back the XDG directories, /etc/zshenv, the login shell and /etc/shells.
#
# Shell integration that belongs to another app or a System Settings concern lives beside its
# owner, which registers it in dotfiles.shell (modules/default.nix). This file links each
# aliases.zsh into $XDG_STATE_HOME/dotfiles/aliases.d/ and each login-env fragment into env.d/;
# an owner registers only while it is on. The startup files read those two directories; whether
# a file is there is the gate.
{ config, lib, ... }:
let
  cfg = config.dotfiles;
  into = dir: lib.mapAttrs' (n: p: lib.nameValuePair ".local/state/dotfiles/${dir}/${n}.zsh" p);
  startup = [
    ".zshenv"
    ".zprofile"
    ".zshrc"
    ".zlogin"
    ".zlogout"
  ];
in
{
  options.dotfiles.apps.zsh = {
    jgrid-net = lib.mkOption {
      type = lib.types.bool;
      description = "the jgrid.net fleet aliases";
    };
    motd = lib.mkOption {
      type = lib.types.bool;
      description = "the login banner, apps/zsh/motd/motd.zsh; its GitHub lines need apps.gh and are left out without it";
    };
  };
  config = {
    dotfiles.provided.formulae = [ "zsh" ];
    dotfiles.validate.zsh = "apps/zsh/validate.zsh";

    dotfiles.shell.aliases = {
      general = "apps/zsh/aliases/general.zsh";
      dotfiles = "apps/zsh/aliases/dotfiles.zsh";
      hardware = "apps/zsh/aliases/hardware.zsh";
      networking = "apps/zsh/aliases/networking.zsh";
    }
    // lib.optionalAttrs cfg.apps.zsh.jgrid-net { jgrid = "apps/zsh/aliases/jgrid.zsh"; }
    // lib.optionalAttrs cfg.apps.zsh.motd { motd = "apps/zsh/motd/motd.zsh"; };

    dotfiles.links =
      lib.listToAttrs (map (n: lib.nameValuePair ".config/zsh/${n}" "apps/zsh/${n}") startup)
      // into "aliases.d" cfg.shell.aliases
      // into "env.d" cfg.shell.env;

    programs.zsh.enable = false;
    programs.bash.enable = false;
    users.users.${config.system.primaryUser}.shell = "${config.homebrew.prefix}/bin/zsh"; # Homebrew's zsh
    environment.shells = [ "${config.homebrew.prefix}/bin/zsh" ]; # /etc/shells, so chsh accepts it
    environment.etc."zshenv".text = ''
      export ZDOTDIR="$HOME/.config/zsh"
      export HOMEBREW_PREFIX="${config.homebrew.prefix}"
    '';
  };
}
