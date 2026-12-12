# tasks

This directory contains the scripts that `Taskfile.yml` starts. The Taskfile evaluates the
selected machine one time. This evaluation is `SHAPE`, and the Taskfile defines its contents.
The Taskfile sends it as JSON to the scripts here.

File names:

- `<task>.zsh` is the body of `task <task>`.
- `<task>-<thing>.zsh` is a helper of that task. With this name, `ls` sorts each helper next
  to its task.
- `messages.zsh` is the shared output library. `bootstrap.zsh` and the activation steps of
  `apps/claude-code/` and `apps/vscode/` also use it.
- A test in `tests/` has the name of the script that it tests, unless the list below shows a
  different script.

The banner at the top of each script tells its purpose, what it uses and its side effects.

`tests/` contains these tests:

- One test for each `<task>-<thing>.zsh` helper. These tests are hermetic. CI also does them.
- `install-checkout.zsh` tests the clone guard in `install.zsh`. CI also does it.
- `ai-checkout.zsh` tests `apps/claude-code/checkout.zsh`. CI also does it.
- `vscode-vsix.zsh` tests `apps/vscode/vsix.zsh`. CI also does it.
- `agent-keys.zsh` tests `apps/git/sign.zsh`, `apps/ssh/config` and `profiles/personal/ssh`: who
  signs and logs in with the Mac's agent keys. CI also does it.
- `validate.zsh` tests three read-backs in `validate.zsh`: a dictionary value, the Firefox Sync
  warning and the display sleep time. It operates only on a Mac.
- `shell-startup.zsh` tests the live shell and measures its cold start time. The limit is 500 ms. It operates only on a Mac.
- `negative.sh` breaks the configuration rules on purpose. It operates in the image.

`validate.zsh` and `audit.zsh` read the evaluation on stdin. They refuse an empty input. They
do not change the system. Their only side effects are temporary files, which they remove.

Pipeline logic in this directory must have a test in `tests/`. Interactive functions and
aliases do not get tests.
