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

What no switch can write, on each laptop with the `personal` profile:

- Raycast's script-command directory (`apps/raycast/`) is registered in Raycast: Settings >
  Extensions > Script Commands > Add Directories.
- Proton VPN's custom DNS server is `127.0.0.1` (`apps/nextdns/`).
- No DNS configuration profile is installed (System Settings > General > Device Management),
  because one overrides the NextDNS proxy while the VPN is off.
- Proton's installer has put `lumo` in `~/.local/bin` (`apps/lumo-code/`).
- Firefox is the default web browser: `BROWSER` is `open` (`apps/firefox/`), which hands a URL
  to whichever browser that is.
- The Mac has its agent signing key, the key Claude Code signs commits with:
  1. `sc_auth create-ctk-identity -l agent-signing -k p-256-ne -t none` makes the key in the
     Secure Enclave.
  2. `cd ~/.ssh && /usr/bin/ssh-keygen -w /usr/lib/ssh-keychain.dylib -K -N ""` writes the
     handle and the public half there. Press Return at the PIN prompt: there is no PIN.
  3. Copy `~/.ssh/id_ecdsa_sk_rk_agent-signing.pub` to `machines/<name>.pub` and commit it.
     After `task install`, this Mac's Claude Code signs with the key; every other Mac trusts it
     after its own install.
  4. `gh ssh-key add ~/.ssh/id_ecdsa_sk_rk_agent-signing.pub --type signing --title agent@<name>`
     registers it, so GitHub shows the commits as verified. A signing key grants no access.
     `gh` needs the scope for it once: `gh auth refresh -h github.com -s admin:ssh_signing_key`.

  The key cannot leave the Mac and has no backup. After a wipe or a logic board repair, do the
  steps again and add the new key to `machines/<name>.pub` as a second line; the old line keeps
  old commits verifying. `task validate` fails when the Mac can no longer sign with a recorded
  key.
- The Mac has its agent login key, the key Claude Code logs in to the jgrid.net fleet and
  pushes to GitHub with:
  1. `sc_auth create-ctk-identity -l agent-login -k p-256-ne -t none` makes the key.
  2. The export in step 2 above writes its handle and public half as well. It asks before it
     overwrites a handle that is already there; answer `y`, the file it writes is the same.
  3. Add the type and key from `~/.ssh/id_ecdsa_sk_rk_agent-login.pub` to
     `jgrid.authorizedKeys` in jgrid.net (`nix/modules/options.nix`), with `agent@<name>` as the
     comment. The hosts take it at their next switch.
  4. `gh ssh-key add ~/.ssh/id_ecdsa_sk_rk_agent-login.pub --type authentication --title
     "agent@<name> login"` registers it at GitHub. `gh` needs the scope for it once:
     `gh auth refresh -h github.com -s admin:public_key`.

  With that line an agent on this Mac is `josh` on every fleet host, and with the key at GitHub
  it pushes as Josh. Removing the line, or the key at GitHub, takes that access away. After a
  wipe, make the key again and replace both. A host that does
  not have the line yet refuses the agent; ssh then tries `~/.ssh/profile.pub` with no agent
  and may print `UNPROTECTED PRIVATE KEY FILE`. That message means only that the host has not
  switched to a list with the key: nothing about that file needs changing.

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
