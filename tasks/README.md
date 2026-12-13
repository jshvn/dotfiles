# tasks

This directory contains the scripts that `Taskfile.yml` starts. The Taskfile evaluates the
selected machine one time. `shape.nix` defines the contents of this evaluation. The Taskfile
sends it as JSON to the scripts here. A file that belongs to one app or one concern is in that
directory instead, such as `apps/claude-code/checkout.zsh` or the read-back of an owner.

File names:

- `<task>.zsh` is the body of `task <task>`.
- `<task>-<thing>.zsh` is a helper of that task. With this name, `ls` sorts each helper next
  to its task.
- `shape.nix` is the evaluation that each read task uses. `task check` also evaluates it for
  each machine and each profile.
- `messages.zsh` is the shared output library. `bootstrap.zsh` and the activation steps of
  `apps/claude-code/` and `apps/vscode/` also use it.
- `validate-sandbox.zsh` is what each `validate.test.zsh` shares (below).
- `<script>.test.zsh` is the test of `<script>.zsh` and sits beside it. Tests of other
  directories sit beside their script too, such as `apps/git/sign.test.zsh`.

The banner at the top of each script tells its purpose, what it uses and its side effects.

`task test` runs every `*.test.zsh` that git lists, so a new test runs before its first commit.
A test that needs a Mac stops with a message on other systems. CI runs them all, and runs
each `validate.test.zsh` on the macOS runner. `modules/negative.test.sh` breaks the configuration
rules on purpose and runs in the image. `apps/zsh/startup.test.zsh` also measures the shell's
cold start against the limit it holds, 500 ms.

`validate.zsh` and `audit.zsh` read the evaluation on stdin. They refuse an empty input.
`validate.zsh` also refuses an input that lacks a path its own sections read; a read-back
that finds its path missing crosses, and the run goes on. They do not change the system.
Their only side effects are temporary files, which they remove.

Pipeline logic in this directory must have a test beside it. Interactive functions and
aliases do not get tests.

## Read-backs

`validate.zsh` reads back what no one owner holds: the machine (its names, the `/etc` links,
Nix's default profile and the state file), the links and generated home files, the profile
directory, the packages and every defaults key. Then it runs the read-back that each owner
registers in `dotfiles.validate`, each after an `[INFO]` line with its name. A read-back is a
`validate.zsh` in the directory of its app or concern. `validate.zsh` sources it, so it has the
banner and no `set -euo pipefail`, and it prints no header of its own. It can use what
`validate.zsh` defines before the loop, and nothing else:

- the functions `j`, `check`, `fail`, `warn`, `info`, `need` and `hotkey_off`
- the variables `$declared`, `$ROOT`, `$CHECKOUT`, `$PROFILE`, `$PROFILE_DIR` and `$STATE`

A read-back runs under the `set -e` of `validate.zsh`, so it guards each command that can
fail. It ends on a command that succeeds, leaves early with `return` and never `exit`, sets no
trap, and assigns none of the names above: a read-back whose last command fails ends
`task validate` there, with no cross, and the read-backs after it never run. When it reads a
path of the evaluation that the contract does not check, it checks that path first:
`need .displaySleep number || return 0` crosses in the words of the contract and ends the
read-back.

`validate-sandbox.zsh` is the shared part of each `validate.test.zsh`. On a Mac it makes a
sandbox home, checkout and state, puts fakes first on `PATH` and gives the real `validate.zsh`
a base declaration that registers no read-back. A test adds its owner's registration and data
with a jq filter (`declaration`), writes the fakes its owner reads (`fake NAME BODY`), runs
`validate DECLARATION [VAR=VALUE...]` and checks the output with `expect NAME PATTERN
[absent]`. `finish` prints the output when a check fails, and exits with the number of
failures.
