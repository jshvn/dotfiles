# cloudflared (Cloudflare Tunnel client): a base app, always on, because the ssh ProxyCommand
# (apps/ssh/cloudflared.zsh) reaches tunnelled hosts through it. The formula, and aliases.zsh:
# the vnc function, which opens Screen Sharing to a host, through its tunnel when it has one.
{ ... }:
{
  dotfiles.provided.formulae = [ "cloudflared" ];
  dotfiles.shell.aliases.cloudflared = "apps/cloudflared/aliases.zsh";
}
