# profiles

A profile contains the configuration for one type of laptop. It sets each choice that the
modules leave open. It also contains the identity that the laptop uses to sign and connect.
Each profile has one directory. Each machine file imports one profile.

| File | Link | Linked by |
|------|------|-----------|
| `default.nix` | None. The machine file imports it. | `machines/<name>.nix` |
| `git` | `~/.config/git/profile`. Contains the email. Turns on commit and tag signing. `apps/git/config` includes it for repositories under `~/git/`. | `apps/git/` |
| `ssh` | `~/.ssh/profile`. Contains the host blocks. `apps/ssh/config` includes it. | `apps/ssh/` |
| `key.pub` | `~/.ssh/profile.pub`. Contains the public key. `git` signs with this key. `ssh` pins it. | `apps/ssh/` |
| `agent.toml` | `~/.config/1Password/ssh/agent.toml`. Selects the keys that the agent offers. | `apps/1password/` |

A profile directory must contain only these files. `profiles/.gitignore` ignores all other
files, so a private key that you copy in by mistake does not get committed. `task validate`
reports a failure for each other file. Keep private keys in 1Password.

`default.nix` sets these options under `dotfiles`:

- `profile` is the name of the profile directory. Its type is an enum of the directories
  here. Thus an incorrect name causes the evaluation to fail.
- `system.<concern>` is true or false. Set it for each concern in `system/`.
- `system.dockApps` lists the Dock apps by name, from left to right. A name is an app in
  `apps/` that is on, or one of the Apple apps that `system/dock.nix` lists. If the list
  names an app that is off, the evaluation fails. `null` leaves the Dock apps alone.
- `apps.<name>.enable` is true or false. Set it for each optional app in `apps/`. This is the
  only way that a profile installs a formula, a cask or an App Store app.
- Some apps have more options than `enable`, for example `nextdns.profile`. The `default.nix`
  of the app declares each option. The description there tells what the option sets.

To work on this repository, turn on `container`, the engine for `task check`, `lint`, `fmt` and
`test`, and `hyperfine`, which `task test` uses to measure the shell start time.

If an option has no default and a profile does not set it, the evaluation fails and shows the
name of the option. Thus each new concern or app needs a decision in each profile. An option
that has a default is optional. If an app that is on needs its value, an assertion fails.

The `work/` profile has no machine file yet. `flake.nix` evaluates it with a synthetic
machine. This keeps the profile correct. When you add an option, set it in `work/` too. When
the work laptop is in scope, add its email and its `key.pub`.

## Add a profile

1. Copy an existing directory to `profiles/<name>/`.
2. In `default.nix`, set `profile = "<name>"`.
3. In `git`, set the email.
4. In `ssh`, set the host blocks.
5. In `key.pub`, put the public key. Copy the key from the 1Password item.
6. In `agent.toml`, set the 1Password item.
7. Enter `git add profiles/<name>`.
8. Enter `task check`.
9. Import the profile in a machine file. See `machines/README.md`.
