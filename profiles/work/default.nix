# The work MacBook; the identity is the files beside this one. No machine file imports it yet;
# the flake check evaluates it under a synthetic machine, so it cannot rot.
{ ... }:
{
  dotfiles = {
    profile = "work";
    system = {
      dock = true;
      finder = true;
      input = true;
      screenshots = true;
      security = true;
      updates = false;
      appearance = true;
      display = true;
      animations = true;
      siri = true;
      dockApps = null;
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
        profile = "work";
        ref = "main";
      };
      cloudflare-warp.enable = false;
      container.enable = true;
      discord.enable = false;
      doggo.enable = true;
      duf.enable = true;
      dust.enable = false;
      eza.enable = true;
      fantastical.enable = true;
      fd.enable = true;
      firefox.enable = true;
      gh.enable = true;
      ghostty.enable = true;
      git-crypt.enable = true;
      gitfox.enable = true;
      go.enable = false;
      grok-build.enable = false;
      htop.enable = true;
      hugo.enable = true;
      hyperfine.enable = true;
      klack.enable = false;
      lumo.enable = false;
      lumo-code.enable = false;
      microsoft-excel.enable = true;
      microsoft-powerpoint.enable = true;
      microsoft-word.enable = true;
      nextdns.enable = false;
      node.enable = false;
      obsidian.enable = false;
      proton-drive.enable = false;
      proton-mail.enable = false;
      protonvpn.enable = false;
      raycast = {
        enable = true;
        freeCmdSpace = false;
      };
      rex.enable = false;
      ruff.enable = true;
      shellcheck.enable = true;
      shfmt.enable = true;
      slack.enable = true;
      spotify.enable = true;
      standard-notes.enable = true;
      terminal.enable = true;
      terraform.enable = false;
      things3.enable = true;
      tlrc.enable = true;
      trippy.enable = true;
      uv.enable = true;
      vscode.enable = true;
      wget.enable = true;
      whois.enable = true;
      zed.enable = true;
      zoom.enable = true;
      zsh = {
        jgrid-net = false;
        motd = false;
      };
    };
  };
}
