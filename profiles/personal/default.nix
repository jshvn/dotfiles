# Josh's personal MacBooks: every System Settings concern, every optional app, the shell and
# pipeline knobs, and the free package choices. The identity is the files beside this one. A
# machine file imports this directory and adds the names it answers to.
{ ... }:
{
  dotfiles = {
    profile = "personal";
    system = {
      dock = true;
      finder = true;
      input = true;
      screenshots = true;
      security = true;
      updates = true;
      appearance = true;
      display = true;
      animations = true;
      siri = true;
      dockApps = [
        "/System/Applications/Apps.app"
        "/System/Applications/Maps.app"
        "/System/Applications/Photos.app"
        "/System/Applications/Messages.app"
        "/Applications/Discord.app"
        "/Applications/Proton Mail.app"
        "/Applications/Firefox.app"
        "/Applications/Fantastical.app"
        "/Applications/Things3.app"
        "/Applications/Obsidian.app"
        "/Applications/Lumo.app"
        "/Applications/Spotify.app"
        "/Applications/Gitfox.app"
        "/Applications/Visual Studio Code.app"
        "/Applications/Rex.app"
        "/Applications/Ghostty.app"
        "/Applications/1Password.app"
        "/System/Applications/FaceTime.app"
        "/System/Applications/App Store.app"
        "/System/Applications/System Settings.app"
        "/System/Applications/iPhone Mirroring.app"
      ];
    };
    apps = {
      raycast = {
        enable = true;
        freeCmdSpace = true;
      };
      ghostty.enable = true;
      rex.enable = true;
      terminal.enable = true;
      vscode = {
        enable = true;
        vsix."jshvn.title-buttons" = "git@github.com:jshvn/vscode-title-buttons.git";
      };
      claude-code = {
        enable = true;
        profile = "personal";
        ref = "main";
      };
      lumo-code.enable = true;
      dust.enable = true;
      wget.enable = true;
      firefox.enable = true;
      terraform.enable = true;
      tlrc.enable = true;
      nextdns = {
        enable = true;
        profile = "2bb66f";
      };
    };
    shell.jgrid-net = true;
    shell.motd = true;
    repo.devToolchain = true;
    packages = {
      formulae = [
        "bat"
        "bottom"
        "duf"
        "fd"
        "git-crypt"
        "go"
        "htop"
        "hugo"
        "node"
        "uv"
      ];
      casks = [
        "1password-cli"
        "alcove"
        "appcleaner"
        "cardhop"
        "cloudflare-warp"
        "discord"
        "fantastical"
        "gitfox"
        "lumo"
        "obsidian"
        "proton-drive"
        "proton-mail"
        "protonvpn"
        "slack"
        "spotify"
        "zed"
        "zoom"
      ];
      mas.Things3 = 904280696;
    };
  };
}
