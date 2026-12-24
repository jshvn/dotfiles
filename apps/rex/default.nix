# Rex (Superlogical's terminal multiplexer): the cask, which links the `rex` CLI; the settings
# chosen in Rex's Settings window, in its defaults domain; and init.lua, its Lua configuration
# (the pane-resize key bindings), which says what goes in it and how to change it. Every switch
# writes the defaults, so a setting changed in Rex goes back at the next one: change it here.
# aliases.zsh is the shell hook that names a session after where its shell is: the path below
# ~/Git, or the name of a git repository anywhere else.
# Rex's agent skill and session hook belong to jshvn/ai (apps/claude-code), and so does whether
# agents name sessions.
#
# The theme is Merino Deep, the terminal palette of jshvn/brand, which apps/ghostty/config also
# carries. Rex keeps its custom themes as one JSON list in the data key Workspace.customThemes,
# which nix-darwin cannot write, so an activation step writes custom-themes.json there: Merino Deep
# alone, as Rex stored it when it imported the theme file. Quit Rex before the switch: a running
# Rex holds the list in memory and writes it back over this one at its next theme change, and
# `task validate` then crosses. After changing the theme, import the new theme file into Rex,
# then copy it back, and put its id in Workspace.darkThemeID:
#   t=$(mktemp) && defaults export com.superlogical.rex "$t" && /usr/libexec/PlistBuddy -c 'Print :Workspace.customThemes' "$t" | jq '[.[] | select(.name == "<name>")]' > apps/rex/custom-themes.json
{ config, lib, ... }:
let
  user = config.system.primaryUser;
in
{
  options.dotfiles.apps.rex.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.rex.enable {
    dotfiles.provided.casks = [ "rex-app" ];
    dotfiles.dock.rex = "/Applications/Rex.app";
    dotfiles.links.".config/rex/init.lua" = "apps/rex/init.lua";
    dotfiles.shell.aliases.rex = "apps/rex/aliases.zsh";
    dotfiles.validate.rex = "apps/rex/validate.zsh";
    system.activationScripts.postActivation.text = ''
      sudo -u ${user} -H defaults write com.superlogical.rex Workspace.customThemes -data "$(/usr/bin/xxd -p ${./custom-themes.json} | tr -d '\n')"
    '';
    system.defaults.CustomUserPreferences."com.superlogical.rex" = {
      "Workspace.appearance" = "dark";
      # Merino Deep, from custom-themes.json
      "Workspace.darkThemeID" = "custom-628B2C89-BE79-4418-B11E-F301DF0EA081";
      "Workspace.tabStyle" = "vertical";
      "Workspace.sidebarPosition" = "left";
      "Workspace.sidebarShowsActivity" = false;
      "Workspace.tabIconTintMode" = "off";
      # lets the `rex` CLI, and the agents using it, act in this app: `rex -C <client> do ...`
      "rex.client.remoteControl" = true;
      # Rex checks for updates by default; this installs them too. The cask is auto_updates, so
      # the switch leaves the version to Rex (modules/homebrew.nix).
      SUAutomaticallyUpdate = true;
    };
  };
}
