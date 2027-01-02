# Machine Reference

## What This Is

Per-machine prose the Nix files cannot express: purpose, hardware narrative, role, special
handling. Declarative state lives in `machines/<name>.nix` (its file name is the name a laptop
answers to; its platform, the profile it imports) and `profiles/<name>/` (every System Settings concern,
every optional app, and the identity files) and is
authoritative; `task show` prints the evaluated result for the selected machine.

Nothing here enumerates apps or switches. That duplication drifts, and the profile already
answers it in one file.

## lerasium

- Purpose: the personal MacBook Pro, daily driver for personal projects and AI/CLI work.
- Hardware: Apple Silicon (`nixpkgs.hostPlatform = "aarch64-darwin"`).
- Profile: `personal`. Full GUI, dev and personal set; the personal git/ssh identity with
  SSH auth and commit signing through the 1Password agent; the jgrid.net aliases.
- Special handling: the steps in "By hand, once" below.

## harmonium

- Purpose: the second personal MacBook.
- Hardware: assumed Apple Silicon; confirm `uname -m` before its first switch and change
  `nixpkgs.hostPlatform` in `machines/harmonium.nix` to `x86_64-darwin` if it prints `x86_64`.
- Profile: `personal`, identical to lerasium's.
- Special handling: `./bootstrap.zsh harmonium` installs it. Then the steps in "By hand,
  once" below.

## By hand, once

What no switch can write, on each laptop with the `personal` profile. `task validate` reads
back the ones macOS reports: the screen lock, the default browser, `lumo`, Klack and the
agent keys.

- Raycast's script-command directory (`apps/raycast/`) is registered in Raycast: Settings >
  Extensions > Script Commands > Add Directories.
- Proton VPN's custom DNS server is `127.0.0.1` (`apps/nextdns/`).
- No DNS configuration profile is installed (System Settings > General > Device Management),
  because one overrides the NextDNS proxy while the VPN is off.
- Proton's installer has put `lumo` in `~/.local/bin` (`apps/lumo-code/`).
- Klack, the developer's own build, is in `/Applications` (`apps/klack/`): the download link
  comes in Klack's email, and the app updates itself.
- The screen locks at once: `sysadminctl -screenLock immediate -password -`
  (`system/security/`).
- Firefox is the default web browser: `BROWSER` is `open` (`apps/firefox/`), which hands a URL
  to whichever browser that is.
- The Mac has its two agent keys, which every agent on it signs and logs in with. The handles
  reach `~/.ssh/` last: from then on agents use the keys, so everything that has to trust them
  comes first.
  1. `sc_auth create-ctk-identity -l agent-signing -k p-256-ne -t none`, and the same with
     `-l agent-login`, make the keys in the Secure Enclave.
  2. In an empty directory, `/usr/bin/ssh-keygen -w /usr/lib/ssh-keychain.dylib -K -N ""` writes
     both handles and public halves. Press Return at the PIN prompt: there is no PIN.
  3. The signing key: copy `id_ecdsa_sk_rk_agent-signing.pub` to `machines/<name>.pub` and
     commit it. Every Mac trusts it after its next install.
  4. The login key: add the type and key from `id_ecdsa_sk_rk_agent-login.pub` to
     `jgrid.authorizedKeys` in jgrid.net (`nix/modules/options.nix`), with `agent@<name>` as the
     comment. The hosts take it at their next switch; until a host has, it refuses the agent.
  5. GitHub: `gh auth refresh -h github.com -s admin:public_key,admin:ssh_signing_key`, then
     `gh ssh-key add id_ecdsa_sk_rk_agent-signing.pub --type signing --title agent@<name>` and
     `gh ssh-key add id_ecdsa_sk_rk_agent-login.pub --type authentication --title
     "agent@<name> login"`.
  6. Take the scopes back: `gh auth refresh -h github.com --remove-scopes
     admin:public_key,admin:ssh_signing_key`. While `gh` has them, any program running as Josh
     can add a key of its own to the account.
  7. Move the four files to `~/.ssh/`.

  The keys cannot leave the Mac and have no backup. After a wipe or a logic board repair, do
  the steps again: add the new signing key to `machines/<name>.pub` as a second line (the old
  line keeps old commits verifying), and replace the login key's line in jgrid.net and its
  entry at GitHub. `task validate` fails on a Mac with a `machines/<name>.pub` whose keys are
  missing or unused, and says what to do. `docs/SECURITY.md` says what the keys reach and how
  to cut them off.
- An agent program is one that runs with `AI_AGENT` set; nothing else has to know about it.
  Claude Code sets the variable itself. Lumo gets it from its alias (`apps/lumo-code/`). Grok
  gets it from `[env]` in its `config.toml` (`jshvn/ai` `grok/`). For another program, use its
  own setting for the environment of the commands it runs (OpenAI's Codex CLI:
  `shell_environment_policy.set` in its config), or start it as `AI_AGENT=<name> <command>`.
  Whatever an agent starts inherits the variable, a shell included; `AI_AGENT=0` turns it off.
- Grok's home moves from `~/.grok` to `$GROK_HOME` (`~/.config/grok`). Quit every Grok
  session first. If `~/.config/grok` does not exist, `mv ~/.grok ~/.config/grok`. If the
  new home already exists, merge the old tree into it: move every file and directory the
  install does not own (`auth.json`, `sessions/`, `memory-v2/`, `agent-host/`,
  `trusted_folders.toml`, and the rest of the live state) and leave the declared
  `config.toml`, `hooks.json`, `AGENTS.md` and `skills` in place. Then start Grok again.
  A session started before the move still has the old home.

## work (profile only)

- Purpose: the work-issued MacBook carrying the work git/ssh identity.
- Status: no machine file yet. `profiles/work/` is kept current and the flake check
  evaluates it under a synthetic machine, so it cannot rot. When the laptop comes into scope,
  fill in the work email (`profiles/work/git`) and add `profiles/work/key.pub` and the key's
  item in `agent.toml`, then add `machines/<its-name>.nix` importing it.
- Role: primary work development machine; the toolchain is a subset of personal's, without
  the jgrid.net aliases or the `*.jgrid.net` SSH host blocks.

## CI

There is no CI machine. GitHub Actions evaluates every machine file and every profile inside
the pinned `nixos/nix` image (`task check`) and runs lint and the hermetic smoke tests; a
macOS runner builds lerasium's closure. It never switches a Mac.
