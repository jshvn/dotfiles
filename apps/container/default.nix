# Apple container (Apple's Linux container runtime): the formula, the engine `task check`, `lint`,
# `fmt` and `test` run the nix image in. With NextDNS on, config.toml too: the proxy holds port 53,
# which breaks DNS inside container VMs, so containers get their own resolvers. Without
# apps/nextdns/ there is no proxy, so no config.toml. aliases.zsh: the docker function, which
# runs container when docker itself is not installed.
{ config, lib, ... }:
let
  cfg = config.dotfiles.apps;
in
{
  options.dotfiles.apps.container.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf cfg.container.enable {
    dotfiles.provided.formulae = [ "container" ];
    dotfiles.shell.aliases.container = "apps/container/aliases.zsh";
    dotfiles.links.".config/container/config.toml" = lib.mkIf (
      cfg ? nextdns && cfg.nextdns.enable
    ) "apps/container/config.toml";
  };
}
