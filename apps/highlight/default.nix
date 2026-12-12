# highlight (syntax highlighter): a base app, always on, because the aliases and functions in
# apps/zsh/ and the git aliases colour their output with it. The formula; merino-deep.theme, its
# theme; env.zsh, the HIGHLIGHT_OPTIONS export that names the theme; and aliases.zsh: the pretty
# function, which formats a JSON, YAML or TOML file with jq, yq or taplo and colours it.
{ ... }:
{
  dotfiles.provided.formulae = [ "highlight" ];
  dotfiles.links.".config/highlight/merino-deep.theme" = "apps/highlight/merino-deep.theme";
  dotfiles.shell.aliases.highlight = "apps/highlight/aliases.zsh";
  dotfiles.shell.env.highlight = "apps/highlight/env.zsh";
}
