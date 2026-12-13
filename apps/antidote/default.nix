# antidote (zsh plugin manager): a base app, always on, because apps/zsh/.zshrc loads the plugins
# in apps/zsh/.zsh_plugins.txt through it. The switch refreshes the plugin bundles after brew
# bundle and home-manager, as the user, in an interactive zsh that is not a login one: .zshrc
# loads antidote and sets ANTIDOTE_HOME, /etc/zshenv supplies HOMEBREW_PREFIX, and .zlogin (the
# MOTD, which calls the network) never runs. Offline, it warns and leaves the bundles as they
# are; the switch goes on.
{ config, ... }:
let
  user = config.system.primaryUser;
  # activation runs as root with nix-darwin's PATH, and this shell never reads .zprofile, which
  # adds Homebrew's
  path = "${config.homebrew.prefix}/bin:/usr/bin:/bin:/usr/sbin:/sbin";
in
{
  dotfiles.provided.formulae = [ "antidote" ];
  system.activationScripts.postActivation.text = ''
    sudo -u ${user} -H env PATH=${path} ${config.homebrew.prefix}/bin/zsh -ic 'antidote update --bundles' </dev/null >/dev/null 2>&1 \
      || echo "antidote: bundle update failed (offline?), bundles unchanged" >&2
  '';
}
