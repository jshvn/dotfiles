# tasks

This directory contains the scripts that `Taskfile.yml` starts. The Taskfile evaluates the
selected machine one time. `shape.nix` defines the contents of this evaluation. The Taskfile
sends it as JSON to the scripts here.

File names:

- `<task>.zsh` is the body of `task <task>`.
- `<task>-<thing>.zsh` is a helper of that task. With this name, `ls` sorts each helper next
  to its task.
- `shape.nix` is the evaluation that each read task uses. `task check` also evaluates it for
  each machine and each profile.
- `messages.zsh` is the shared output library. `bootstrap.zsh` and the activation steps of
  `apps/claude-code/` and `apps/vscode/` also use it.
- `<script>.test.zsh` is the test of `<script>.zsh` and sits beside it. Tests of other
  directories sit beside their script too, such as `apps/git/sign.test.zsh`.

The banner at the top of each script tells its purpose, what it uses and its side effects.

`task test` runs every `*.test.zsh` that git lists, so a new test runs before its first commit.
A test that needs a Mac stops with a message on other systems. CI runs them all, and runs
`validate.test.zsh` on the macOS runner. `modules/negative.test.sh` breaks the configuration
rules on purpose and runs in the image. `apps/zsh/startup.test.zsh` also measures the shell's
cold start; the limit is 500 ms.

`validate.zsh` and `audit.zsh` read the evaluation on stdin. They refuse an empty input.
`validate.zsh` also refuses an input that does not have a path that it reads. They
do not change the system. Their only side effects are temporary files, which they remove.

Pipeline logic in this directory must have a test beside it. Interactive functions and
aliases do not get tests.
