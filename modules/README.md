# modules

This directory contains the plumbing. It declares the options that each profile sets. It
turns these options into nix-darwin and home-manager configuration. A profile does not refer
to a file here. A profile only sets `dotfiles.*` options.

The comment at the top of each file tells what the file declares. `default.nix` declares the
registries that apps and concerns fill: `dotfiles.links`, the links into the checkout;
`dotfiles.validate`, the read-backs that `task validate` runs (`tasks/README.md`);
`dotfiles.shell.aliases` and `dotfiles.shell.env`, the shell integration that `apps/zsh/` links
into `aliases.d/` and `env.d/`; and `dotfiles.dock`, the app bundles that `system/dock/` can
put in the Dock.

A module does not install. Each formula, cask and App Store app is an app in `apps/`.

The modules enforce these rules. If you break a rule, the evaluation fails.

- Each optional option has no default. Thus each profile must set it.
- A profile must not list a bundled VS Code extension again. `apps/vscode/default.nix` makes
  this check.
- `dotfiles.profile` must name a directory in `profiles/`. `default.nix` makes this check.
- Each `dotfiles.links` source must be in the repo, and each `dotfiles.validate` entry must
  name a file in the repo. `default.nix` makes these checks.

`modules/negative.test.sh` breaks each rule to prove that the rule works.

## Add a module

1. Declare each option with `lib.mkOption`. If a profile must choose a value, do not give a
   default.
2. If the module needs a tool, add the tool as an app in `apps/`.
3. Supply links through `dotfiles.links`.
4. Supply shell integration through `dotfiles.shell.aliases` and `dotfiles.shell.env`.
5. Import the module in `default.nix`.
