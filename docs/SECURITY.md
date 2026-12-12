# Security: Bootstrap Trust Chain

## What This Document Covers

The trust chain `bootstrap.zsh` establishes on a fresh machine: what is fetched, from where,
how (or whether) each artifact is verified, and which trust anchors the installer inherits
from. Scope is Nix, which the script installs; go-task, which it runs from the Nix store; and
Homebrew, which the first switch installs; and the audit signals emitted before each. It also
covers the agent keys: what they reach, what does and does not protect them, and how to cut
them off. Josh's own SSH key lives in 1Password; Claude hook secret-scanning lives in the
jshvn/ai repo.

The per-machine security boundary is explicit selection: every switch keys off the machine
name `task setup` wrote to `$XDG_STATE_HOME/dotfiles/machine`, never a hostname or an
environment variable.

---

## Bootstrap Trust Chain

### Step 1 -- Nix, the official multi-user installer

- **What is downloaded:** the Nix install script, then the Nix release tarball it fetches.
- **From where:** `https://nixos.org/nix/install` (a redirect to `releases.nixos.org`); the
  tarball from `releases.nixos.org`, with the SHA-256 the script embeds.
- **How it is verified:** the script, HTTPS only, no checksum pin; the tarball, by the SHA-256
  inside the script.
- **What it does with sudo:** creates the `/nix` APFS volume (`/etc/synthetic.conf`,
  `/etc/fstab` through `vifs`), the `nixbld` group and build users, the `nix-daemon` launchd
  job and `/etc/nix/nix.conf`; prepends a block sourcing `nix-daemon.sh` to `/etc/zshrc` and
  `/etc/bashrc`, keeping `.backup-before-nix` copies.
- **Why this trust boundary is accepted:** it is the upstream installer, the same path
  jgrid.net's Macs use. `bootstrap.zsh` downloads it to a file first and prints the path, so
  it can be read before the consent keypress; the script then runs from that file, not from a
  pipe.
- **Audit signal:** before running it, `bootstrap.zsh` prints an `AUDIT:` block to stderr
  naming the source URL and the trust note, then requires a single keypress read from
  `/dev/tty` (Enter to proceed; any other key aborts). Consent from the terminal means
  bootstrap cannot run through a `curl ... | zsh` pipe.

### Step 2 -- go-task, for the first run

- **What is downloaded:** the go-task store path the flake's locked nixpkgs names
  (`nix run --inputs-from <checkout> nixpkgs#go-task`). Nothing is installed: every later run
  uses the go-task Homebrew installs.
- **From where:** `cache.nixos.org`; the nixpkgs source from GitHub.
- **How it is verified:** Nix checks the store path's signature against the cache's key; the
  nixpkgs source by the content hash `flake.lock` pins.
- **Why this trust boundary is accepted:** the same anchors every switch already trusts.

### Step 3 -- Homebrew installer, run by the first switch

- **What is downloaded:** the Homebrew install shell script (`install.sh`).
- **From where:** `https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh`.
- **How it is verified:** HTTPS only. No checksum pin. No signature verification.
- **What it does with sudo:** runs as the user (it refuses root), creates `/opt/homebrew` and
  hands it to the user, and installs the Xcode Command Line Tools if they are missing. Its
  sudo calls reuse the password the switch just asked for.
- **Why this trust boundary is accepted:** the canonical install path published by `brew.sh`;
  a checksum pin would need updating on every installer change for little gain over HTTPS.
- **Audit signal:** none of its own. `modules/homebrew.nix` runs it inside the switch, only
  when `/opt/homebrew/bin/brew` is missing, after printing `installing Homebrew...`; the
  password the switch asks for is the consent.

### Every switch

`darwin-rebuild switch` fetches the nixpkgs, nix-darwin and home-manager sources
`flake.lock` pins (by content hash) and any store paths from `cache.nixos.org`, each
signature-checked against the cache's key. Nix supplies nix-darwin, home-manager, the Nix
(`nixVersions.latest`) that replaces the installer's as both the daemon and the default
profile, nixpkgs' CA bundle at `/etc/ssl/certs/ca-certificates.crt` and the NextDNS proxy the
root daemon runs (`apps/nextdns/`); every package Josh uses, go-task included, comes from
Homebrew, with its bottle checksums.

---

## Threat Model

| Threat | Mitigation | Residual Risk |
|--------|------------|---------------|
| MITM on `raw.githubusercontent.com` or `nixos.org` during an installer fetch | TLS only | Real -- accepted as the cost of an unpinned install path |
| Compromise of the GitHub mirror or `releases.nixos.org` serving an installer | HTTPS only; the Nix script is saved and can be read before it runs | Real -- documented |
| Compromise of a Homebrew bottle in the CDN | SHA-256 validated by `brew` | Mitigated |
| Compromise of formula metadata declaring a wrong SHA-256 | Formula commits are PR-reviewed by Homebrew | Mitigated |
| A tampered store path from `cache.nixos.org` | Nix verifies the narinfo signature | Mitigated |
| A flake input moved under the same name | `flake.lock` pins content hashes | Mitigated |
| Local user runs bootstrap with a hostile `$DOTFILEDIR` | `bootstrap.zsh` resolves it from `$0` | Mitigated |
| A process running as Josh replaces a program root runs with no password | The one root daemon (`apps/nextdns/`) runs from the Nix store, which root alone can write; `task validate` reads it back | Mitigated for the daemon. The switch runs as root from a checkout Josh's account can write: the password it asks for is the gate |

---

## Trust Anchors

1. **Apple.** macOS itself, `curl`, `sh`, `zsh`, the system TLS trust store.
2. **GitHub Inc.** `raw.githubusercontent.com` and `ghcr.io`, and the flake inputs
   `flake.nix` declares and `flake.lock` pins (the nixpkgs, nix-darwin and home-manager
   sources).
3. **The Homebrew project.** The install script, formula metadata, the bottling pipeline.
4. **The NixOS Foundation.** `nixos.org`, `releases.nixos.org`, `cache.nixos.org` and its
   signing key, and the nixpkgs sources the lock pins.
5. **The nix-darwin and home-manager projects.** The module code the lock pins and the
   switch evaluates.

---

## Agent Keys

Each Mac with a `machines/<name>.pub` holds two Secure Enclave keys that agents use with no
1Password and no approval (`docs/DECISIONS.md` has the decisions).

### What they reach

- `agent-signing` signs commits. It is a signing key on the GitHub account and grants nothing.
- `agent-login` logs in as `josh` on every jgrid.net host, where `josh` has sudo without a
  password, and is an authentication key on the GitHub account: it fetches and pushes whatever
  Josh's own key can.
- GitHub write reaches further than the key lists suggest, because three repositories install
  themselves: jgrid.net `master` on the fleet at 04:00, dotfiles `master` and ai `main` on the
  Macs at the next `update`, the switch running as root. A ruleset on each default branch
  takes changes by pull request only. That bounds the ssh key; the `gh` token in the keychain
  can still merge a pull request.

### What protects them, and what does not

- The private halves cannot be exported, so a copied disk, a backup or a stolen file holds no
  key, and access ends when access to the Mac ends.
- Any process running as Josh on the Mac can use the keys in place, without a prompt.
  `AI_AGENT` chooses which key git and ssh use; it is not a boundary, and neither are the
  hooks in jshvn/ai, which a command can route around.
- Before these keys an agent needed 1Password unlocked and approving; a locked 1Password was a
  stop. It no longer is: an agent on either Mac can push and log in at any hour.
- An agent reads what it is pointed at: a web page, a repository, a log on a fleet host. Text
  there can steer it, and it now holds these keys while it reads.
- Nothing alerts on an agent login or push. Misuse would show by its effects.

### Cutting a Mac's keys off

In this order, from any device that is not the Mac in question:

1. GitHub, Settings, SSH and GPG keys: delete `agent@<name> login` and `agent@<name>`. If the
   Mac itself is suspect, also revoke GitHub CLI under Applications, which ends its `gh` token.
2. Cloudflare Zero Trust: revoke the Mac's device and Josh's active sessions. The fleet has no
   open ssh port, so this cuts both ways in before any host has switched.
3. jgrid.net: remove the Mac's line from `jgrid.authorizedKeys`, merge, and `task apply-all`
   from the other Mac.
4. The Mac, if it is still in hand: `sc_auth list-ctk-identities`, then
   `sc_auth delete-ctk-identity -h <hash>` for both keys.
5. Afterwards, on each host: read `~josh/.ssh/authorized_keys` (aluminum reads that file too)
   and the recent logins, and rotate the host's 1Password service account token if anything
   was entered.

---

## What This Document Does NOT Cover

- **Josh's own SSH key** -- each profile's `profiles/<name>/` holds its public key (`key.pub`)
  and the 1Password agent config (`agent.toml`, which keys the agent offers, in order);
  `apps/1password/env.zsh` exports `SSH_AUTH_SOCK` and `apps/ssh/config` sets `IdentityAgent`
  for his connections.
- **Claude hook secret-scanning** -- the jshvn/ai repo.
- **Per-machine credential management** -- no secret enters the repo; Josh's SSH and signing
  key stays in 1Password, and each Mac's agent keys in that Mac's Secure Enclave.

---

## How to Audit

```bash
# What bootstrap will run (Step 1), or read the copy bootstrap.zsh saved:
curl -fsSL https://nixos.org/nix/install | less

# What the first switch will run when Homebrew is missing (Step 3):
curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh | less
```

---

## Future Hardening

Not in scope:

- **Pinned-checksum installers.** Vendor both install scripts at a known commit and verify
  their checksums before execution. Eliminates the residual Step 1 and Step 3 risk at the cost
  of installer staleness.

Structural regressions are gated: `.github/workflows/ci.yml` evaluates every machine and
profile, lints, runs the hermetic tests and builds lerasium's closure on every push to `master`
and every pull request.
