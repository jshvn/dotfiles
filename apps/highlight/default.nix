# highlight (syntax highlighter): a base app, always on, because the aliases and functions in
# apps/zsh/ and the git aliases colour their output with it. The formula, and aliases.zsh: the
# pretty function, which formats a JSON, YAML or TOML file with jq, yq or taplo and colours it.
{ ... }:
{
  dotfiles.provided.formulae = [ "highlight" ];
  dotfiles.shell.aliases.highlight = "apps/highlight/aliases.zsh";
}
