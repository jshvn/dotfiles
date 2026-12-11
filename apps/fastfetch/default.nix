# fastfetch (system summary): a base app, always on. The formula, and aliases.zsh: the info
# function, which prints onefetch inside a git work tree and fastfetch anywhere else. The login
# banner prints fastfetch too.
{ ... }:
{
  dotfiles.provided.formulae = [ "fastfetch" ];
  dotfiles.shell.aliases.fastfetch = "apps/fastfetch/aliases.zsh";
}
