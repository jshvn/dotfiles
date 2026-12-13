{ config, lib, ... }:
let
  cfg = config.dotfiles;
  user = config.system.primaryUser;
  # Apple's own apps, which nothing in apps/ installs
  builtIn = {
    app-store = "/System/Applications/App Store.app";
    apps = "/System/Applications/Apps.app";
    facetime = "/System/Applications/FaceTime.app";
    iphone-mirroring = "/System/Applications/iPhone Mirroring.app";
    maps = "/System/Applications/Maps.app";
    messages = "/System/Applications/Messages.app";
    photos = "/System/Applications/Photos.app";
    system-settings = "/System/Applications/System Settings.app";
  };
  known = builtIn // cfg.dock;
  bundle =
    name:
    known.${name}
      or (throw ''dotfiles.system.dockApps: no Dock entry "${name}"; an app in apps/ has one only while it is on. Known: ${lib.concatStringsSep ", " (builtins.attrNames known)}'');
in
{
  options.dotfiles.system.dock = lib.mkOption {
    type = lib.types.bool;
    description = "Desktop & Dock, Spaces edge switch, window tiling and restore";
  };

  # the one non-bool under system: the app list is a profile's choice, the rest of the Dock is not
  options.dotfiles.system.dockApps = lib.mkOption {
    type = lib.types.nullOr (lib.types.listOf lib.types.str);
    description = "the Dock's apps by name, left to right: an app in apps/ that is on, or one of Apple's own (system/dock/); null leaves them alone";
  };

  options.dotfiles.dock = lib.mkOption {
    type = lib.types.attrsOf lib.types.str;
    default = { };
    description = "name -> .app bundle: what dockApps may name; an app registers its own, under its directory name";
  };

  config = lib.mkIf cfg.system.dock {
    dotfiles.validate.dock = "system/dock/validate.zsh";
    system.defaults.dock = {
      orientation = "bottom";
      tilesize = 45;
      autohide = true;
      mineffect = "genie";
      show-recents = false;
      mru-spaces = false;
      wvous-br-corner = 1;
      autohide-delay = 0.0;
      autohide-time-modifier = 0.15;
      # written before Homebrew installs the casks, so on a Mac's first switch a cask app is
      # missing from the Dock until the next switch rewrites the list and restarts the Dock
      persistent-apps = lib.mapNullable (map bundle) cfg.system.dockApps;
      persistent-others = [
        {
          folder = {
            path = "${config.users.users.${user}.home}/Downloads";
            arrangement = "date-added";
            showas = "fan";
          };
        }
      ];
    };
    # keys without a typed option
    system.defaults.CustomUserPreferences."com.apple.dock" = {
      wvous-br-modifier = 0;
      workspaces-edge-delay = 1000.0;
    };
    # the restart dialog's "Reopen windows when logging back in"
    system.defaults.CustomUserPreferences."com.apple.loginwindow".TALLogoutSavesState = false;
    system.defaults.WindowManager = {
      EnableTilingByEdgeDrag = true;
      EnableTopTilingByEdgeDrag = true;
      EnableTiledWindowMargins = false;
    };
  };
}
