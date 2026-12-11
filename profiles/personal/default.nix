# Josh's personal MacBooks: every System Settings concern and every optional app. The identity
# is the files beside this one. A machine file imports this directory and adds the names it
# answers to.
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
      "1password-cli".enable = true;
      alcove.enable = true;
      appcleaner.enable = true;
      bat.enable = true;
      biome.enable = true;
      bottom.enable = true;
      cardhop.enable = true;
      claude-code = {
        enable = true;
        profile = "personal";
        ref = "main";
      };
      cloudflare-warp.enable = true;
      container.enable = true;
      discord.enable = true;
      doggo.enable = true;
      duf.enable = true;
      dust.enable = true;
      eza.enable = true;
      fantastical.enable = true;
      fd.enable = true;
      firefox.enable = true;
      gh.enable = true;
      ghostty.enable = true;
      git-crypt.enable = true;
      gitfox.enable = true;
      go.enable = true;
      htop.enable = true;
      hugo.enable = true;
      hyperfine.enable = true;
      lumo.enable = true;
      lumo-code.enable = true;
      microsoft-excel.enable = false;
      microsoft-powerpoint.enable = false;
      microsoft-word.enable = false;
      nextdns = {
        enable = true;
        profile = "2bb66f";
      };
      node.enable = true;
      obsidian.enable = true;
      proton-drive.enable = true;
      proton-mail.enable = true;
      protonvpn.enable = true;
      raycast = {
        enable = true;
        freeCmdSpace = true;
      };
      rex.enable = true;
      ruff.enable = true;
      shellcheck.enable = true;
      shfmt.enable = true;
      slack.enable = true;
      spotify.enable = true;
      standard-notes.enable = false;
      terminal.enable = true;
      terraform.enable = true;
      things3.enable = true;
      tlrc.enable = true;
      trippy.enable = true;
      uv.enable = true;
      vscode = {
        enable = true;
        vsix."jshvn.title-buttons" = "git@github.com:jshvn/vscode-title-buttons.git";
      };
      wget.enable = true;
      whois.enable = true;
      zed.enable = true;
      zoom.enable = true;
      zsh = {
        jgrid-net = true;
        motd = true;
      };
    };
  };
}
