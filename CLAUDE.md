# Dotfiles v3 -- Project Instructions for AI Agents

## What This Is

macOS laptops declared as one nix-darwin configuration each. `machines/<name>.nix` names the
laptop and imports a profile (lerasium and harmonium import `profiles/personal/`); the
profile sets every option and carries the identity; `modules/`, `system/` and `apps/` declare
the options and turn them into nix-darwin and home-manager configuration. Nix evaluates and activates; Homebrew installs
every package but the program a root daemon runs; the shell is the repo's own zsh, linked
straight from the checkout (out-of-store symlinks) so an edit is live without a switch.

Three stages: evaluate (`nix eval` of the selected machine through `tasks/shape.nix`),
activate (`task install`: fast-forward, `darwin-rebuild switch`, `brew upgrade --formula`),
read back (`task validate` walks the evaluation against the live system).

| Concept | Location |
|---------|----------|
| Machine (platform, profile import, clone path when not the default; the file name is the hostname) | `machines/<name>.nix` |
| A Mac's agent signing key, the public half | `machines/<name>.pub` |
| Profile: every switch (`default.nix`) and the identity (git overlay, ssh host blocks, public key, 1Password agent config) | `profiles/<name>/` |
| Plumbing (user, profile, link registry, install registry, shell, homebrew) | `modules/` |
| macOS settings, one file per System Settings concern | `system/` |
| Applications: everything installed, one directory each | `apps/` |
| What the Taskfile runs, and the tests | `tasks/`; each test is `<script>.test.zsh` beside its script |
| zsh: startup files, theme, functions, aliases, MOTD | `apps/zsh/` |
| Active machine name (machine-local) | `$XDG_STATE_HOME/dotfiles/machine` |
| Alias and login-env gates (machine-local, made by the switch) | `$XDG_STATE_HOME/dotfiles/aliases.d/`, `env.d/` |

## Finding Things

- Locked decisions, scope boundaries, constraints: `docs/DECISIONS.md`. Revisit only with
  new evidence.
- Every top-level concept directory has a README saying what belongs there and how to name it.
- Operator surface: `setup`, `install`, `prune`, `rollback`; `show`, `diff`, `validate`, `audit`;
  `check`, `lint`, `fmt`, `test`. Bare `task` prints the banner.
- Verifying a change: the `jshvn-verifying-dotfiles-changes` skill (change type to exact
  commands, the tier model, the one-check rule).

## Gotchas

What the file system will not tell you:

- `nix flake check` on a git checkout sees only tracked or staged files. `git add -A` before
  `task check`, or a new file is silently absent from the evaluation.
- The clone's path is `dotfiles.checkout` and nothing else: `~/Git/personal/dotfiles` unless
  the machine file sets it. Every link points there, `.zshrc` finds `$DOTFILEDIR` by following
  its own link, `validate` and `audit` read it from the evaluation, and `tasks/install.zsh` refuses
  to run from any other clone. No module or script writes the path itself.
- Every optional option has no default (`system.<concern>`, `apps.<name>.enable`,
  `apps.zsh.jgrid-net`, `apps.zsh.motd`, `apps.raycast.freeCmdSpace`). Adding
  one means setting it in every profile, `profiles/work/` included, or `task check` fails
  naming it.
- Everything installed is an app. A formula, a cask or an App Store id is named only in an
  `apps/<name>/default.nix`, through `dotfiles.provided`; a profile only switches apps, and no
  module installs. `apps/README.md` has the conventions and the steps.
- A launchd daemon runs as root with no password, so its program is a nixpkgs store path
  (`apps/nextdns/` runs `pkgs.nextdns`), never a file under the Homebrew prefix, which Josh's
  account can write. It is the one nixpkgs package and moves with `flake.lock`. At boot launchd
  starts daemons before the store volume is mounted and never retries a program it did not
  find, so a daemon is declared with `command`, which nix-darwin runs behind
  `/bin/wait4path /nix/store`, never with `serviceConfig.ProgramArguments`. `task validate`
  reads back that the daemon waits for the store and runs its program from it.
- `apps/git/config` includes the profile's overlay with `includeIf "gitdir/i:~/git/"`, never a
  plain include: jshvn/ai's git-identity hook reads the expected commit email from includeIf
  blocks and passes every commit when it finds none. `profiles/README.md` lists the files a
  profile directory may hold.
- An agent signs and logs in with the Mac's own keys, not through 1Password. A process is an
  agent when `AI_AGENT` is set (and not `0`, `false`, `no` or `off`): Claude Code sets it on what
  it runs, Lumo's alias sets it, Grok's config sets it, and any other program gets it from its
  own settings or from `AI_AGENT=<name> <command>`. Two things read it, where a key is used: `apps/git/sign.zsh`,
  git's signing program, and the `Match exec` at the top of `apps/ssh/config`, which tags the
  connection; `profiles/personal/ssh` names the hosts a tagged connection uses the agent key
  for. The marker selects a key and is not a boundary: any process running as Josh can use the
  keys directly. Whatever an agent starts inherits it, a shell included; `AI_AGENT=0` turns it
  off.
- The agent keys are two Secure Enclave keys made by hand once per Mac (`docs/MACHINES.md`):
  `agent-signing` and `agent-login`, with handles `~/.ssh/id_ecdsa_sk_rk_agent-signing` and
  `~/.ssh/id_ecdsa_sk_rk_agent-login`. `machines/<name>.pub` records the signing key's public
  half: every Mac's `allowed_signers` trusts it as `agent@<name>` (`apps/git/`), and on that Mac
  `task validate` requires both keys and reads back that an agent's git and ssh use them. The
  login key's public half is recorded only in jgrid.net (`jgrid.authorizedKeys`) and on the
  GitHub account, never here. `git signers` prints who signed each commit.
- `apps/ssh/config` includes the profile inside `Match all`, after the block that tags an
  agent's connection: an `Include` written straight after a `Match` block belongs to that
  block and is read only when it holds.
- Links only through `dotfiles.links` (home path to checkout path); a source the repo does not
  have fails the evaluation. Two home files are not
  links into the checkout: home-manager generates `~/.config/git/allowed_signers` (`apps/git/`,
  from the profile's `key.pub` and every `machines/<name>.pub`) and `~/Pictures/Screenshots/.keep`
  (`system/screenshots/`).
  Shell integration only through `dotfiles.shell.aliases` and `dotfiles.shell.env`: the switch
  links an enabled owner's file into `aliases.d/` or `env.d/`, and the startup files source
  whatever is there. `.zshrc` globs `apps/zsh/functions/` directly and never globs
  `apps/zsh/aliases/`. A function that exists for one tool is in that tool's `aliases.zsh`.
- Every read task runs one `nix eval` (`tasks/shape.nix`, the Taskfile's `EVAL`) and pipes the JSON on: `validate` and `audit`
  to a script in `tasks/`, `show` and `diff` to jq. `homebrew.casks` and `homebrew.taps` are
  lists of records: read `.name`. Reading a renamed option's alias prints a
  `trace: Obsolete option` line, so the shape drops dock's `expose-group-by-app`. `task check` evaluates the
  shape for every machine and profile, and `tasks/validate.zsh` crosses on a path it reads that
  the shape lacks: a field validate reads is added in both.
- `tasks/validate.zsh` reads back what no one owner holds, then sources the `validate.zsh` each
  app or concern registers in `dotfiles.validate`, inside its own `mkIf`: registering is the
  switch. A read-back checks a path beyond its registration with `need` first;
  `tasks/README.md` lists what it can use, and its `validate.test.zsh` runs on
  `tasks/validate-sandbox.zsh`.
- Activation runs as root. A step that must run as the user is
  `sudo -u ${config.system.primaryUser} -H ...` with an explicit `PATH` if it needs Homebrew.
  What an activation script runs is copied into the store with its generation (`${./.}`,
  `${./file}`); everything else is linked straight from the checkout. nix-darwin's activate
  runs under `set -e` and moves `/run/current-system` only after `postActivation`, so a user
  step that depends on the network or hardware ends in `|| echo ... >&2` and leaves the
  read-back to `task validate`.
- nix-darwin writes a nested defaults value whole, never merging: the symbolic hotkeys
  (`AppleSymbolicHotKeys` 64 in `apps/raycast/`; 60, 61, 65 in `system/input/`) stay
  `-dict-add` activation scripts, each value an XML plist from `lib.generators.toPlist`:
  `defaults` reads old-style text (`{enabled = 0;}`) as strings, and macOS keeps a
  string-typed hotkey on.
  nix-darwin has no `-currentHost` writes: ByHost keys go through home-manager's
  `targets.darwin.currentHostDefaults`. `tasks/validate.zsh` reads every defaults key back; a
  nix-darwin group it has no row for is a cross, so a new group needs a row in its `DOMAIN`
  table.
- This repo declares three `/etc` files: `/etc/zshenv` (ZDOTDIR and HOMEBREW_PREFIX), `/etc/shells`
  (Homebrew zsh, through `environment.shells` in `apps/zsh/`) and
  `/etc/ssh/ssh_known_hosts` (GitHub's host keys, `apps/ssh/`); nix-darwin also writes
  `/etc/nix/nix.conf` and others of its own. nix-darwin refuses any `/etc` file it did not
  write ("Unexpected files in /etc"): rename it `.before-nix-darwin`, as a Mac's first
  `task install` does for `/etc/zshenv` and `/etc/shells`. `programs.zsh` and `programs.bash` stay
  off; nix-darwin leaves Apple's `/etc/zshrc`, `/etc/zprofile` and `/etc/bashrc` alone, and
  the Nix installer's block at the top of `/etc/zshrc` and `/etc/bashrc` is what puts `nix`
  on an interactive shell's PATH. A non-interactive shell does not have it: `Taskfile.yml`
  calls nix by its absolute path, `/nix/var/nix/profiles/default/bin/nix` (`NIX`), because a
  Taskfile `env:` entry cannot override the caller's PATH. The switch points that default profile
  at `nix.package`, so the installer's own Nix lasts only until the first switch.
- `task install` and `task rollback` run `sudo darwin-rebuild`, which prompts for a password.
  An agent cannot answer it: print the command, let Josh run it, read the result.
- Neither the switch nor `task install` uninstalls (`homebrew.onActivation.cleanup = "none"`);
  install ends by listing what is beyond the declaration. `task prune` (`tasks/prune.zsh`) is
  `brew bundle cleanup`, which also reaches App Store apps, VS Code extensions and go, cargo,
  uv, npm and krew installs; it uninstalls only on a y at brew's prompt, so an agent's run lists
  and removes nothing. Brew is always read with `HOMEBREW_NO_AUTO_UPDATE=1` and stdin from
  `/dev/null` where nothing may prompt.
- A version `task install` does not move (a lock input, the image tag, a `uses:` line, a tag
  ref) needs a check in `tasks/install-pins.zsh`, or `update` never says it is stale. Renovate
  (`renovate.json` extends the shared `jshvn/renovate-config` preset) reads the workflows'
  `uses:` lines and no other pin here. A `uses:` line is `owner/repo@<commit> # <tag>`; the pin
  check compares that tag with the latest release.
- A Mac's first `task install` (no `/run/current-system` yet) clears the way itself, after the
  build succeeds: the symlinks at every `dotfiles.links` path go, anything else there moves to
  `<path>.before-dotfiles`, and `/etc/zshenv` and `/etc/shells` move to `*.before-nix-darwin`.
  `./bootstrap.zsh <machine>` is the whole install. What no switch can write (a setting inside
  Raycast or Proton VPN, Proton's `lumo` installer) is set by hand, once, and listed per
  machine in `docs/MACHINES.md`.
- `path` is the zsh array tied to `$PATH`; never use it as a variable name (lint fails it). The `nixos/nix`
  image has no `sed`: mutate files in checks with bash `${var//old/new}`. `nix fmt` outside a
  git checkout needs `--tree-root`.
- `task install` and `task diff` leave a `result` symlink in the repo root; it is ignored.
- Every `.zsh` carries the three-label banner (Purpose / Depends on / Side effects between
  `# ===` rules); one that is run, not sourced (anything outside `apps/zsh/` but an `aliases.zsh`,
  an `env.zsh` or `tasks/messages.zsh`), sets `set -euo pipefail`. `tasks/lint.zsh` enforces
  these over every file git lists (tracked, or new and not ignored), plus `zsh -n`, `bash -n`
  for a `.sh` and, on a Mac, `swiftc -typecheck` for a `.swift`. It fails a line that holds
  `/opt/homebrew` or `/usr/local` in any source but markdown; in a `.zsh`, `~/.config`,
  `~/.cache`, `~/.local/share` or `~/.local/state` (or the `$HOME` or `/Users/<name>` form)
  where the `XDG_*_HOME` variable belongs, the path being written only as a variable's default
  (`${XDG_CACHE_HOME:-$HOME/.cache}`), and `path` as a variable; and anywhere, an emoji or an
  AI attribution line. `# lint-allow: <tag>` on the line lets it through: `hardcoded-prefix`,
  `hardcoded-xdg`, `path-variable`, `emoji`. A comment line passes the first three. A script
  that talks to the user does it through `tasks/messages.zsh`; lint does not check that. The Taskfile uses `{{.ROOT_DIR}}` and passes
  it as `DOTFILEDIR` to the install scripts and the tests; `validate`, `audit`, `prune` and
  `lint` find the root from their own path.
- Machine identity is explicit (`task setup -- <name>`); never infer from hostname.
- One concept per file, flat directories: one alias topic / function / machine / concern per
  file. A directory nests only to keep a file beside its owner.
- A test is `<script>.test.zsh` beside the script it tests; `task test` is the single
  aggregator and runs every one git lists, so a test that needs a Mac skips itself elsewhere. The repo tree holds
  source only; no generated file is tracked.
- AI tooling config lives in `jshvn/ai` (`~/Git/personal/ai`): `apps.claude-code` clones it at
  the pinned ref and calls that repo's contract, `task setup -- <profile>` then `task install`,
  with `CLAUDE_CONFIG_DIR` and `GROK_HOME` passed explicitly (those CLIs read them; activation
  has no login environment); `task validate` runs its `task validate`. Dotfiles reads nothing
  else inside it.
- No AI attribution and no emojis anywhere, markdown included (`task lint` fails both). Public
  keys only as `profiles/<name>/key.pub` and `machines/<name>.pub`.
