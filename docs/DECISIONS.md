# Decisions, Scope, and Constraints

Locked decisions with rationale. The point is to prevent re-litigation; revisit only with
new evidence. Referenced from CLAUDE.md.

## Key Decisions

| Decision | Rationale |
|----------|-----------|
| nix-darwin evaluates and activates; Homebrew installs (v3, 2026-10-10) | The two earlier objections did not survive: go-task coexists with Nix (jgrid.net runs its fleet behind a go-task wrapper, and this repo keeps one), and the macOS 27 blocker (nix-darwin issue 1866) was a mac-app-util bug, not a nix-darwin one. What it buys: a small declaration (Nix modules plus a handful of scripts); the three declaration rules are module-system errors; non-defaults state (login shell, `/etc` files, launchd jobs) is native; generations give rollback; CI is a two-minute Linux evaluation; one mental model with jgrid.net. What it costs: sudo on every switch, a switch that takes 30 s to 2 min, and `/nix` on disk holding nix-darwin, home-manager, the Nix daemon nix-darwin runs and its CA bundle. |
| No nixpkgs packages, no nix-homebrew, no `environment.systemPackages`; the switch installs Homebrew | Every formula, cask, Mac App Store app and VS Code extension stays on Homebrew, rolling. When Homebrew is missing, the switch runs Homebrew's own installer just before `brew bundle` (`modules/homebrew.nix`), so the declaration, not bootstrap, owns getting Homebrew onto a Mac; Homebrew then updates itself on every switch, the day a release ships. A cask whose app updates itself is left to that updater (`HOMEBREW_NO_UPGRADE_AUTO_UPDATES_CASKS`), because brew quits an app to upgrade it. nix-homebrew is out: it holds Homebrew at a version its maintainer bumps by hand, weeks behind, and switches self-update off, and the pinning and rollback it buys are worth nothing on machines that never roll back. The lock file pins only nix-darwin's own inputs; bootstrap runs go-task once from the locked nixpkgs to reach the first switch and installs nothing from it. |
| The terminal is the repo's own zsh | Homebrew zsh is the login shell; the repo's startup files, theme, MOTD, functions and aliases run, all of them in `apps/zsh/`. A function that exists for one tool is in that tool's directory. `programs.zsh` and `programs.bash` are off, so nix-darwin leaves Apple's `/etc/zshrc`, `/etc/zprofile` and `/etc/bashrc` alone; the Nix installer's block at the top of `/etc/zshrc` and `/etc/bashrc` is the one startup change. This repo declares three `/etc` files: `/etc/zshenv` (ZDOTDIR and HOMEBREW_PREFIX), `/etc/shells` (Homebrew zsh, through `environment.shells`) and `/etc/ssh/ssh_known_hosts` (GitHub's host keys); nix-darwin also writes `/etc/nix/nix.conf` and others of its own. |
| Three option namespaces, no concept called "features" | `dotfiles.system.<concern>`, `apps.<name>`, `profile`. Every optional switch has no default: a profile sets each one true or false or evaluation fails naming it. That is the every-flag-accounted rule, enforced by the module system. |
| Everything installed is an app, one directory each, owning everything about it | Install, config files, shell integration and any system setting that exists only for that app. A tool with nothing but an install is a directory too, holding one `default.nix`: a formula, a cask or an App Store id is named nowhere but `apps/`, a profile only switches apps on and off, and a tool's first config file lands in its directory without touching a profile. `apps/default.nix` imports every directory beside it. A formula that only the files of one app call is installed by that app. A base app (what the shell, the tasks or every profile's identity uses) has no switch and is always on. |
| A profile's Dock names apps, not paths | `system.dockApps` is a list of names. Each app registers the path of its bundle as `dotfiles.dock.<name>` while it is on, and `system/dock.nix` holds Apple's own. A Dock that names an app that is off fails the evaluation, so no dead tile reaches a Mac. |
| Bundled extensions and derived taps | A profile may not list an extension VS Code bundles: an assertion fails. A tap-qualified formula implies its tap, and that is the only way a tap is declared. |
| A profile is a directory that carries its identity | One identity per laptop, so the profile is the identity: `profiles/<name>/` holds the switches (`default.nix`) beside the git overlay, the ssh host blocks, the public key and the 1Password agent config. git, ssh and 1Password are base apps that link the selected profile's files, and in every profile Josh signs and connects through the 1Password agent. A profile directory holds those five files and nothing else (`profiles/.gitignore`), so a private key cannot be committed. |
| An agent signs with the Mac's own key | Claude Code's commits are signed by a Secure Enclave key made on each Mac (`sc_auth`, not exportable, no Touch ID), so an agent needs no 1Password and no approval, and nothing on the Mac can be copied to sign somewhere else. `machines/<name>.pub` records the public half; every Mac trusts every Mac's key as `agent@<name>`, and both that key and Josh's are signing keys on his GitHub account, so each commit is his and its signature says who made it and where (`git signers`). Only Claude Code is pointed at the key, through the environment in its settings; a shell Josh opens signs through 1Password. A key in a 1Password vault read with a service account token is not used: the token on disk fetches the key, so it is as easy to copy as a key file, and signing would wait on 1Password's service. On a laptop the split is a convention, because an agent in a terminal that 1Password has approved can still reach Josh's key. |
| An agent logs in to the jgrid.net fleet as `josh`, with the Mac's own key | Josh's decision (2026-12-11): agents run commands, read stats and update files on fleet hosts with his rights, and `josh` has sudo without a password there, so an agent on a Mac that holds the key is root across the fleet with no approval. The key is a second Secure Enclave key (`agent-login`), separate from the signing key, which is meant to grant nothing. Its public half is one line in jgrid.net's `jgrid.authorizedKeys`; removing that line revokes it. `profiles/personal/ssh` selects the key for `*.jgrid.net` only in Claude Code's processes, so a shell Josh opens and every other host stay on the 1Password agent. Cloudflare Access is unchanged: the `-ssh` names still need its browser login once the 24-hour session ends. ssh certificates are not used: they need a signing service to run. |
| An agent pushes to GitHub with the same login key | Josh's decision (2026-12-11): no GitHub App. Each Mac's `agent-login` key is an authentication key on his account, so Claude Code fetches and pushes over ssh without 1Password, and can do there whatever his own key can: push to any repository he can, default branches included where his account bypasses the rules. One key serves the fleet and GitHub because each keeps its own list: removing it at GitHub leaves the fleet alone, and the other way round. Commits stay signed by the separate signing key, which grants nothing. `gh` is not part of this: it uses its own token from the keychain. |
| Every link goes through `dotfiles.links`; shell gates are links | home-manager installs each entry as an out-of-store symlink, so an edit is live without a switch and `task validate` reads each back. An enabled app's or concern's `aliases.zsh` is linked into `$XDG_STATE_HOME/dotfiles/aliases.d/`, login-env fragments into `env.d/`; the startup files source those directories, and a file's presence is the gate. |
| Explicit machine selection at setup | `task setup -- <name>` (which `./bootstrap.zsh <name>` runs on a new Mac) writes the state file the Taskfile reads; the hostname is the name of `machines/<name>.nix`. Nothing infers the machine from the live hostname; that has bitten us before. |
| One machine file per physical laptop, named after it | `lerasium` and `harmonium` import `profiles/personal/`. The work laptop is out of scope until it has a machine file; `profiles/work/` stays and the flake check evaluates it under a synthetic machine so it cannot rot. |
| `task install` always fast-forwards, then switches | No per-machine auto-update knob. The pull is warn-only: offline, a dirty tree or a diverged branch never block the switch. |
| Read-back validation stays | Nix activates state but never reads it back. One evaluation of the declaration feeds `show`, `diff`, `validate` and `audit`; `tasks/validate.zsh` reads each declared thing back from the live system: shell plumbing, hostname, links, identity, packages, the jshvn/ai checkout and every macOS default. |
| CI is the container | `nix flake check`, `nix fmt -- --ci` and the negative suite run in the pinned `nixos/nix` image on an ubuntu runner, with lint and the hermetic smoke tests beside them. A macOS runner, in parallel, installs Nix and builds lerasium's closure without switching. The switch, brew bundle, the live shell and the read-back tiers run only on a Mac. |
| `task prune` uninstalls what is no longer declared, after asking | The switch never uninstalls (`cleanup = "none"`), so a first switch and a rollback never remove anything. `task install` only lists what is installed beyond the declaration. Removing it is its own task, named in the menu, because `brew bundle cleanup` reaches past Homebrew: App Store apps, VS Code extensions and go, cargo, uv, npm and krew installs. Brew asks before it removes anything; `--force` would answer for it, and `task prune` never passes it. A y also resets Homebrew's trust store to the grants the Brewfile declares. |
| Starship draws the prompt | One file, `apps/starship/starship.toml`, declares a one-line prompt: `user@host:path$`, then pills for command time, exit code, sudo, jobs, terraform workspace, nix shell and git, each shown only when it applies. Starship renders synchronously, about 20 ms a prompt (measured 2026-10-11). Language-version modules stay off: `nodejs` adds about 60 ms a prompt, and `python` reports the system Python, not the one `uv` runs. The rounded pill ends are Nerd Font glyphs: Ghostty draws its built-in symbols, Terminal.app (`apps/terminal/`) and VS Code use JetBrainsMono Nerd Font Mono. |
| One command per Mac; no curl-to-shell except Homebrew's and Nix's own installers | `./bootstrap.zsh <machine>` installs Nix, selects the machine and runs the first `task install`, which clears the way for nix-darwin and home-manager itself and installs Homebrew, so the install has no one-time procedure to remember. A setting no switch can write (inside Raycast or Proton VPN, Proton's `lumo` installer) is set by hand, once, and listed per machine in `docs/MACHINES.md`. Both installers are HTTPS-only. The Nix installer is consent-gated and downloaded to a file first so it can be read before it runs; Homebrew's runs inside the switch, as the user, with no prompt of its own: the password the switch asks for is the consent (`docs/SECURITY.md`). |
| One concept per file; README per top-level directory | Reduces AI's inference burden; every directory teaches itself. |
| atium moved to `jshvn/jgrid.net` on 2026-09-23 | Its runtime needs (tunnel pair, secrets, nightly switch, healthcheck) were the NixOS common layer's; nix-darwin gave them a launchd backend. This repo is laptops-only. |
| No Spaces / Mission Control speed tweak; `system.animations` covers AppKit only | Measured on macOS 27.0 (2026-09-22): the Dock renders the ~1.2 s desktop slide itself and exposes no duration key. The legacy Dock keys (`expose-animation-duration`, `springboard-*-duration`, `workspaces-swoosh-animation-off`) exist in no macOS 27 binary, and `com.apple.WindowManager AnimationSpeed`, `ExposeSpringResponse`, `ExposeSpringDampingRatio` and `com.apple.dock mission-control-transition` all time identical to stock. Do not re-add them; revisit only if a later 27.x adds a key. |
| AI tooling config lives in `jshvn/ai`, not here | Claude Code is one tool among several. The seam is `apps.claude-code.{profile,ref,dir}` and that repo's documented contract: the switch clones it at the ref and runs its `task setup -- <profile>` and `task install` (passing `CLAUDE_CONFIG_DIR`, which activation's environment lacks); `task validate` runs its `task validate`. No environment variable carries the profile. Per-machine variation is a profile in that repo. |
| VS Code `settings.json` stays unmanaged | It lives under `~/Library/Application Support/Code/User`, not XDG; `apps/vscode/` is where it would go. |
| Firefox Sync first; the repo holds only what Sync does not carry | Sync owns bookmarks, history, passwords, add-ons and the preferences on its list; none of that goes through git. The rest (the toolbar layout, the sidebar, the default search engine and a few preferences) is a policy in the `org.mozilla.firefox` defaults domain, which needs no profile path and survives app updates; each preference wins at every launch. A preference that joins Sync's list leaves the repo: `task validate` warns, reading the list from the installed Firefox. Enterprise policies make Firefox's Settings say the browser is managed by an organization. |

## Out of Scope

Explicit boundaries with reasoning. The point is to prevent re-litigation; revisit only with
new evidence.

- **Linux / Windows / WSL** -- macOS-only is a deliberate simplification. All target machines
  are macOS laptops.
- **Servers** -- every server, Mac or not, is a jgrid.net fleet host.
- **nixpkgs packages, nix-homebrew, mac-app-util** -- Homebrew installs everything (above);
  mac-app-util was the source of nix-darwin issue 1866.
- **chezmoi / stow / yadm** -- a tool dependency that overlaps with what the switch does.
- **fish / nu / bash** -- zsh is the chosen shell.
- **Replacing go-task** -- locked; it is the operator surface over darwin-rebuild and nix eval.
- **Hostname-based machine detection** -- burned us before. Explicit `task setup -- <machine>`
  only.
- **Inline profile branching in shared files** -- behavior varies only through the
  declaration: what a profile sets and the links the switch makes.
- **Auto-detection of identity / capabilities** -- the declaration is the source of truth.
- **The work laptop** -- until it has a machine file.
- **`sysadminctl -screenLock immediate`** -- wants the account password on a tty a switch does
  not have; a one-time manual step per machine.
- **Raycast's own hotkey** -- Raycast keeps it in its own database; only Raycast cloud sync
  carries it. The Spotlight half (symbolic hotkey 64) is declared.

## Performance and Security Constraints

- **Performance target** -- interactive shell cold start under 500 ms (`task test`
  measures it on a Mac); a converged `task install` is one `darwin-rebuild
  switch` plus `brew update` and `brew bundle` (30 s to 2 min).
- **Security** -- no curl-to-shell except the Nix and Homebrew installers
  (`docs/SECURITY.md`); no secrets in the repo; public SSH keys only.
- **Idempotency** -- a converged `task install` changes nothing: `task diff` shows no closure
  change and `brew bundle check` is satisfied.

## Tooling Versions

| Tool | Pinned by | Reason |
|------|-----------|--------|
| nixpkgs, nix-darwin, home-manager (26.11 line) | `flake.lock` | the evaluator; `task check` and CI evaluate against the lock |
| Nix on the Mac: the daemon, the GC job, the default profile | `nixVersions.latest` in `flake.lock`'s nixpkgs | one Nix for the shell, the Taskfile and the switch; move the image below with it |
| Nix 2.36.0, the `nixos/nix` image by digest | `Taskfile.yml` | check, fmt, lint and the negative suite run the same image on a laptop and in CI |
| `go-task` >= 3.37 | Homebrew, `apps/go-task/`; bootstrap's first run, the locked nixpkgs | `for:` loops and the `OS` template function in `Taskfile.yml` |
| `jq` >= 1.7 | Homebrew, `apps/jq/` | the evaluation JSON every read task consumes |
| GitHub Actions `uses:` lines | a commit with its release tag in the trailing comment, `owner/repo@<commit> # <tag>`; `gh api repos/<owner>/<repo>/releases/latest --jq .tag_name` names the release | never written from memory; a tag can be moved, a commit cannot |

`task install` moves none of these pins, nor macOS (`system/updates.nix` turns automatic installs
off). It ends with `tasks/install-pins.zsh`, which warns about each one that is behind upstream
and names the bump: a lock input only once it is behind and its locked commit is over seven
days old, since nixpkgs' release branch moves every day or two. Renovate (`renovate.json`
extends the shared `jshvn/renovate-config` preset) reads the `uses:` lines and no other pin
here; the pin check covers those lines too.
