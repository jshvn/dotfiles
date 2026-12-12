# Homebrew installs every formula, cask and App Store app, rolling, against /opt/homebrew. The
# switch installs Homebrew itself when it is missing, with Homebrew's own installer, and Homebrew
# updates itself on every switch after that. A switch is an update, so `task install` upgrades:
# the switch upgrades what the Brewfile lists, except a cask whose app updates itself, then
# tasks/install.zsh upgrades every other formula. The switch never uninstalls, so a first switch
# and a rollback never remove anything: `task prune` lets brew list what is installed beyond the
# declaration and uninstall it only after asking.
{ config, lib, ... }:
{
  homebrew = {
    enable = true;
    onActivation = {
      autoUpdate = true;
      upgrade = true;
      cleanup = "none";
      extraEnv = {
        # XDG_CONFIG_HOME as apps/zsh/.zshenv exports it; sudo drops it, and brew keeps its trust
        # store under it: the grants the Brewfile's `trusted: true` writes must land where the
        # shell reads
        XDG_CONFIG_HOME = "${config.users.users.${config.homebrew.user}.home}/.config";
        # A cask whose app updates itself (auto_updates) keeps its own updater. Brew would
        # otherwise upgrade one whose app is older than the cask, and quit the app to do it: the
        # terminal `task install` runs in is such a cask.
        HOMEBREW_NO_UPGRADE_AUTO_UPDATES_CASKS = "1";
      };
    };
  };

  # nix-darwin aborts a switch when Homebrew is missing; the step below installs it instead
  system.checks.text = lib.mkBefore "INSTALLING_HOMEBREW=1";

  # Runs right before nix-darwin's brew bundle. The installer refuses root, so it runs as the
  # user and its own sudo calls reuse the password the switch just took. A failed install lets
  # the rest of the switch finish; nix-darwin's step then reports Homebrew missing.
  system.activationScripts.homebrew.text = lib.mkBefore ''
    if [ ! -x ${config.homebrew.prefix}/bin/brew ]; then
      echo >&2 "installing Homebrew..."
      sudo -u ${config.system.primaryUser} -H env NONINTERACTIVE=1 PATH=/usr/bin:/bin:/usr/sbin:/sbin \
        /bin/bash -c "$(/usr/bin/curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" ||
        echo >&2 "Homebrew install failed; task install tries again"
    fi
  '';
}
