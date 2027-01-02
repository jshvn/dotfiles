# zsh

This directory contains zsh: the install and the full shell configuration. Each login shell
and each interactive shell uses it. The switch links the five startup files into `$ZDOTDIR`
(`~/.config/zsh`). These links are out-of-store symlinks to the checkout. Thus a change here
applies in the next shell.

## Files

- `default.nix` installs the formula, makes it the login shell and links the startup files.
  It writes `/etc/zshenv` and adds the login shell to `/etc/shells`. It declares the two
  options that a profile sets, `apps.zsh.motd` and `apps.zsh.jgrid-net`. It links each file
  that an app or a concern registers in `dotfiles.shell.aliases` or `dotfiles.shell.env`
  (`modules/default.nix` declares both) into `aliases.d/` or `env.d/`.
- `validate.zsh` reads back the XDG directories and `$ZDOTDIR`, `/etc/zshenv`, the login shell
  and `/etc/shells`. `default.nix` registers it.
- `.zshenv`, `.zprofile`, `.zshrc`, `.zlogin` and `.zlogout` are the startup files. zsh reads
  them in its documented sequence. Each file has one role:
  - `.zshenv` exports the XDG variables, `CLAUDE_CONFIG_DIR` and `GROK_HOME`. zsh always reads
    it, so keep it small.
  - `.zprofile` operates for a login shell. It loads the Homebrew shellenv. Then it reads
    each fragment in `$XDG_STATE_HOME/dotfiles/env.d/`.
  - `.zshrc` operates for an interactive shell. It loads antidote, the theme and the
    functions. Then it reads each file in `$XDG_STATE_HOME/dotfiles/aliases.d/`.
  - `.zlogin` operates after `.zshrc` for a login shell. It shows the MOTD.
  - `.zlogout` operates when a login shell exits.
- `theme.zsh` starts the Starship prompt and sets the man-page colours. `.zshrc` reads
  it after antidote loads the OMZ library and the plugins. The prompt itself is
  `apps/starship/starship.toml`. Its rounded pill ends need a Nerd Font: Ghostty has
  one built in, and `apps/terminal/` sets Terminal.app's.
- `.zsh_plugins.txt` is the antidote plugin manifest. `use-omz` must be the first entry.
- `aliases/<topic>.zsh` contains the aliases for one topic that belongs to the shell itself.
  The topics are general, dotfiles, hardware, networking and jgrid. `default.nix` registers
  each file in `dotfiles.shell.aliases`.
- The aliases and the functions of another app or a System Settings concern are in the
  directory of that owner. For example, `apps/<name>/aliases.zsh` and
  `system/finder/aliases.zsh`. The owner registers them.
- An alias file has no gate. The switch links the file into `aliases.d/` only when its owner
  is on. `.zshrc` reads the files that are there.
- `functions/<name>.zsh` contains one function. The filename is the function name.
- `functions/helpers/_dotfiles_<name>.zsh` contains a private primitive. The functions use
  these primitives. `.zshrc` reads them first.
- `motd/` contains the MOTD: `motd.zsh` and the fastfetch configuration it reads. The switch
  links `motd.zsh` into `aliases.d/` when the profile sets `apps.zsh.motd`, so the `motd`
  function exists only there. The mark (from brand.ijosh.com), the GitHub lines, the
  local-repo line and the health line are cached in `$XDG_CACHE_HOME/dotfiles/motd/` by
  background jobs, so the banner never waits on the network.

`.zshrc` finds the checkout from its own path: it is two directories below the root.

## Add an alias topic

1. Create `aliases/<topic>.zsh` with the banner.
2. In `default.nix`, add `<topic> = "apps/zsh/aliases/<topic>.zsh"` to
   `dotfiles.shell.aliases`. If the topic depends on an option, put it in
   `lib.optionalAttrs`.
3. Enter `task install`.

## Add aliases for an app or a concern

1. Create `apps/<name>/aliases.zsh` or `system/<concern>/aliases.zsh`.
2. In the `default.nix` of that directory, register the file as
   `dotfiles.shell.aliases.<name>`.

## Add a login-shell fragment

Use a fragment for an environment variable that an app needs. Only a login shell, and what it
starts, has the variable. `.zshenv` holds a variable only when no app owns the tool, or when the
variable must also hold in a shell that no login shell started.

1. Create `apps/<name>/env.zsh`.
2. Register the file as `dotfiles.shell.env.<name>`. `.zprofile` reads it.

## Add a function

If the function exists for one tool, put it in the `aliases.zsh` of that tool, for example
`host` in `apps/doggo/aliases.zsh`. If not, create `functions/<name>.zsh`.

In both places, put the docstring comment on the line that defines the function.
`functionlist` prints that line.

A primitive that other functions call goes in `functions/helpers/`. Its name starts with
`_dotfiles_`.

## Performance budget

A cold interactive shell must start in less than 500 ms. On a Mac, `task test` measures the
start time with `hyperfine --warmup 1 --runs 5 'zsh -lic exit'`. The test fails if the time is
more than the limit, `COLD_START_BUDGET` in `startup.test.zsh`. Measure again after each change
to a plugin or a startup file.

## References

- `../../CLAUDE.md` contains the project conventions.
- `../../docs/DECISIONS.md` tells why the terminal uses the zsh of this repository.
