# cloudflared (Cloudflare Tunnel client): a base app, always on, because the ssh ProxyCommand
# (apps/ssh/cloudflared.zsh) and the vnc function reach tunnelled hosts through it.
{ ... }:
{
  dotfiles.provided.formulae = [ "cloudflared" ];
}
