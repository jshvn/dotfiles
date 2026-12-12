# apps

Each thing that Homebrew installs is an app. Each app has one directory. The directory contains
all the parts of that app:

- The install. This is a formula, a cask or an App Store app in `dotfiles.provided`.
- The configuration files. `dotfiles.links` links each file from the checkout.
- The shell integration. The switch links `aliases.zsh` into `aliases.d/` and `env.zsh` into
  `env.d/`. The switch does this only when the app is on.
- The system settings that only this app uses.

An app that has only an install has a directory too. That directory contains only
`default.nix`. Only the files in `apps/` name a formula, a cask or an App Store app. A profile
sets apps on or off.

The comment at the top of each `default.nix` tells what the app is and what its directory
contains.

A base app has no `enable` option and is always on: the shell, the identity of a profile or
the tasks do not work without it. Its comment says "a base app" and tells what uses it. To
list the base apps, enter `grep -l 'a base app' apps/*/default.nix`.

Each other app has an `enable` option with no default. Thus each profile must set it to true
or false.

## Conventions

- A configuration file has the same basename as its destination. For example,
  `apps/tlrc/config.toml` links to `~/.config/tlrc/config.toml`.
- Each shell integration file has the three-label banner. It contains only functions, aliases,
  exports or zsh hooks.
- A shell integration file has no gate. The switch links the file only when the app is on.
  That is the gate.
- A function that exists for one tool is in the `aliases.zsh` of that tool. A function that
  belongs to the shell itself is in `zsh/functions/`.
- A formula that only the files of one app call is installed by that app. For example,
  `whois/` installs rdap, libpsl and coreutils, because only its function calls them.
- A program that a root daemon runs comes from nixpkgs, not from Homebrew. The account of Josh
  can write the Homebrew prefix, and root alone can write the Nix store. `nextdns/` names its
  program by the store path and has no `dotfiles.provided` entry.

## Add an app

1. Create `apps/<name>/default.nix`. Use the name of the formula or the cask as the name of
   the directory. Declare `options.dotfiles.apps.<name>.enable` with no default.
2. Under `config = lib.mkIf ...`, declare the parts of the app:
   - `dotfiles.provided.formulae`, `dotfiles.provided.casks` or `dotfiles.provided.mas` for
     the install.
   - `dotfiles.links` for the configuration files.
   - `dotfiles.shell.aliases.<name>` or `dotfiles.shell.env.<name>` for the shell
     integration.
   - `dotfiles.dock.<name>` for the path of the `.app` bundle, if a profile can put the app in
     the Dock.
3. Put the configuration files and `aliases.zsh` in the same directory. A script there can have
   a `<script>.test.zsh` beside it; `task test` runs it.
4. Enter `git add apps/<name>`. `apps/default.nix` imports each directory, but the evaluation
   sees only the files that git tracks.
5. Set `dotfiles.apps.<name>.enable` in each profile. If a profile does not set it,
   `task check` fails.

To give configuration to an app that has only an install, put the file in the directory of
the app and add its link to `default.nix`. The profiles do not change.
