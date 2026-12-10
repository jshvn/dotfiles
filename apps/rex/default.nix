# Rex (Superlogical's terminal multiplexer): the cask, which links the `rex` CLI; the settings
# chosen in Rex's Settings window, in its defaults domain; and init.lua, its Lua configuration
# (key bindings, actions, resume rules), which says how to change it. Every switch writes the
# defaults, so a setting changed in Rex goes back at the next one: change it here. Rex's agent
# skill and session hook belong to jshvn/ai (apps/claude-code), and so does whether agents name
# sessions.
{ config, lib, ... }:
{
  options.dotfiles.apps.rex.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.rex.enable {
    dotfiles.provided.casks = [ "rex-app" ];
    dotfiles.links.".config/rex/init.lua" = "apps/rex/init.lua";
    system.defaults.CustomUserPreferences."com.superlogical.rex" = {
      "Workspace.appearance" = "dark";
      # Merino Dark, the theme apps/ghostty/config names
      "Workspace.darkThemeID" = "merino-dark";
      "Workspace.tabStyle" = "vertical";
      "Workspace.sidebarPosition" = "left";
      "Workspace.sidebarShowsActivity" = false;
      "Workspace.tabIconTintMode" = "off";
      # lets the `rex` CLI, and the agents using it, act in this app: `rex -C <client> do ...`
      "rex.client.remoteControl" = true;
      # Rex checks for updates by default; this installs them too. The cask is auto_updates, so
      # brew leaves the version to Rex.
      SUAutomaticallyUpdate = true;
    };
  };
}
