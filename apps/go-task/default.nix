# go-task (the `task` runner): a base app, always on, because every operator command is a task in
# Taskfile.yml. The formula, and the `t` alias.
{ ... }:
{
  dotfiles.provided.formulae = [ "go-task" ];
  dotfiles.shell.aliases.go-task = "apps/go-task/aliases.zsh";
}
