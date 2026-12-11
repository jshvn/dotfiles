# apps

Each thing that Homebrew installs is an app. Each app has one directory. The directory contains
all the parts of that app:

- The install. This is a formula, a cask or an App Store app in `dotfiles.provided`.
- The configuration files. `dotfiles.links` links each file from the checkout.
- The shell integration. The switch links `aliases.zsh` into `aliases.d/` and `env.zsh` into
  `env.d/`. The switch does this only when the app is on.
- The system settings that only this app uses.

An app that has only an install has a directory too. That directory contains only
`default.nix`. Only the files in `apps/` name a formula, a cask or an App Store app. A profile
sets apps on or off.

This table shows the apps that have more than an install:

| App | Option | Contents |
|-----|--------|----------|
| `1password/` | None. This is a base app. | Installs the cask. Links `agent.toml` from the profile. `env.zsh` sets `SSH_AUTH_SOCK`. `README.md` tells how to turn on the SSH agent. |
| `claude-code/` | `apps.claude-code.{enable,profile,ref,dir}` | Installs the cask. Keeps the jshvn/ai checkout at its ref. Selects the profile in that checkout and does its `task install`. `checkout.zsh` does these steps in an activation step. It uses `tasks/install-repo-sync.zsh` to fast-forward. Aliases `c` to `claude`. |
| `cloudflared/` | None. This is a base app. | Installs the formula. The ssh ProxyCommand uses it. `aliases.zsh` adds the `vnc` function, which opens Screen Sharing to a host, through the Cloudflare tunnel of that host when it has one. |
| `container/` | `apps.container.enable` | Installs the formula: Apple `container`, the engine for `task check`, `lint`, `fmt` and `test`. When nextdns is on, links `config.toml` to `~/.config/container/config.toml`: the NextDNS proxy holds port 53, so containers get their own resolvers. |
| `doggo/` | None. This is a base app. | Installs the formula. `aliases.zsh` adds the `host` function, which looks up the DNS records of a host. |
| `dust/` | `apps.dust.enable` | Installs the formula. Links `config.toml`. Adds the `dust` and `fs` aliases. |
| `eza/` | None. This is a base app. | Installs the formula. Links `theme.yaml`. |
| `fastfetch/` | None. This is a base app. | Installs the formula. `aliases.zsh` adds the `info` function, which shows onefetch in a git work tree and fastfetch in each other directory. The MOTD also uses fastfetch. |
| `firefox/` | `apps.firefox.enable` | Installs the cask. `env.zsh` sets `BROWSER`. Writes a Firefox policy with what Firefox Sync does not carry: the toolbar from `toolbar.json`, the sidebar, the default search engine and a few preferences. `default.nix` tells how to copy a toolbar changed in Firefox back. `task validate` warns when Sync starts carrying one of them. |
| `ghostty/` | `apps.ghostty.enable` | Installs the cask. Links `config`. Adds the `g` launcher. |
| `git/` | None. This is a base app. | Installs git and git-delta. Links `config` and `ignore`. Links `functions/`, one script per alias too long for one line; the alias in `config` runs it. Links the `git` file of the profile. `config` includes that file for repositories under `~/git/`. |
| `highlight/` | None. This is a base app. | Installs the formula. The aliases and the functions of `zsh/` use it to colour their output. `aliases.zsh` adds the `pretty` function, which formats a JSON, YAML or TOML file with jq, yq or taplo. |
| `lumo-code/` | `apps.lumo-code.enable` | Installs nothing: Proton's installer puts `lumo` in `~/.local/bin`. You run it by hand, one time on each machine. `env.zsh` sets `LUMO_HOME` and puts `~/.local/bin` last on PATH. Aliases `lumo` to `lumo --mode yolo`. `task validate` crosses when the binary is missing or Proton AG did not sign it. |
| `nextdns/` | `apps.nextdns.{enable,profile}` | Installs the formula. Runs it as a launchd daemon: a DNS-over-HTTPS proxy on 127.0.0.1 for the NextDNS profile, with Proton VPN on or off. Points the DNS of Wi-Fi and the USB Ethernet adapter at it, with 1.1.1.1 second for the few seconds after a network change when the proxy does not answer. Proton's custom DNS server must be 127.0.0.1, and no DNS configuration profile may be installed. You set both by hand, one time on each machine. The proxy holds port 53, so `container/` gives containers their own resolvers. `task validate` asks test.nextdns.io if the queries come through the proxy. |
| `raycast/` | `apps.raycast.{enable,freeCmdSpace}` | Installs the cask. Contains the script command directory. You must register this directory in Raycast manually. When `freeCmdSpace` is true, turns off the Spotlight Cmd+Space shortcut. |
| `rex/` | `apps.rex.enable` | Installs the cask, which links the `rex` CLI. Writes Merino Deep, the terminal palette of jshvn/brand, as its only custom theme from `custom-themes.json` in an activation step, and selects it; quit Rex before the switch, since a running Rex writes its own list back. Writes the settings chosen in Rex's Settings window to its defaults domain: dark appearance, vertical tabs in a left sidebar, remote control on, updates installed on their own. Links `init.lua`, the Lua configuration: the key bindings that resize panes. `aliases.zsh` names a session after the git repository of its shell, when the shell starts and on each `cd`. jshvn/ai carries Rex's agent skill and session hook. |
| `ssh/` | None. This is a base app. | Installs openssh. Links `config`, which sends each host through the 1Password agent. `cloudflared.zsh` is the ProxyCommand for the tunnel. Links `ssh` and `key.pub` from the profile. Writes the GitHub host keys to `/etc/ssh/ssh_known_hosts`. |
| `starship/` | None. This is a base app. | Installs the formula. Links `starship.toml`, the prompt. `zsh/theme.zsh` starts it. |
| `terminal/` | `apps.terminal.enable` | Installs the JetBrains Mono Nerd Font cask. Writes the Clear Dark profile from `clear-dark.terminal` in an activation step, and makes it the default and startup profile. `default.nix` tells how to copy a profile changed in Terminal back. |
| `terraform/` | `apps.terraform.enable` | Installs the formula from the HashiCorp tap. `env.zsh` sets `CHECKPOINT_DISABLE`. |
| `tlrc/` | `apps.tlrc.enable` | Installs the formula. Links `config.toml`. `env.zsh` sets `TLRC_CONFIG`. |
| `trippy/` | None. This is a base app. | Installs the formula. Links `trippy.toml`, the theme: the terminal's background and palette in place of trippy's own bars and dialogs. `zsh/aliases/networking.zsh` aliases `traceroute` to it. |
| `vscode/` | `apps.vscode.{enable,extensions,vsix}` | Installs the cask and the bundled extensions. A profile can add more extensions. A profile can also add an extension from a VSIX in the repository of that extension. `vsix.zsh` installs these in an activation step. `env.zsh` sets `VISUAL`, which makes VS Code the git commit editor, and `COPILOT_HOME`. |
| `wget/` | `apps.wget.enable` | Installs the formula. Links `wgetrc`, which keeps the HSTS cache in `~/.cache`. `env.zsh` sets `WGETRC`. |
| `whois/` | None. This is a base app. | Installs the formula. `aliases.zsh` adds the `whois` function, which asks RDAP first and then this client. The function also uses rdap, libpsl, coreutils and grc. |
| `zsh/` | `apps.zsh.{motd,jgrid-net}`. This is a base app. | Installs the formula: the login shell. Contains the full shell configuration: the startup files, the theme, the functions, the aliases and the MOTD. Writes `/etc/zshenv` and `/etc/shells`. Declares `dotfiles.shell.aliases` and `dotfiles.shell.env`, where each app registers its shell integration. `README.md` gives the details. |

Each other directory contains only `default.nix`, which installs the formula, the cask or the
App Store app that has the name of the directory. The comment at the top of the file tells
what the app is. For a base app, the comment also tells what uses it.

A base app has no `enable` option and is always on. zsh is the login shell. Its files do not
work without eza and starship, and they alias `traceroute` to trippy. The identity of each
profile uses git, ssh and 1Password. The other base apps are the tools that the functions,
the aliases and the tasks call: antidote, cloudflared, coreutils, doggo, fastfetch, go-task,
grc, grep, highlight, jq, libpsl, mas, onefetch, rdap, taplo, whois and yq.

Each other app has an `enable` option with no default. Thus each profile must set it to true
or false.

## Conventions

- A configuration file has the same basename as its destination. For example,
  `apps/tlrc/config.toml` links to `~/.config/tlrc/config.toml`.
- Each shell integration file has the three-label banner. It contains only functions, aliases,
  exports or zsh hooks.
- A shell integration file has no gate. The switch links the file only when the app is on.
  That is the gate.
- A function that exists for one tool is in the `aliases.zsh` of that tool. A function that
  belongs to the shell itself is in `zsh/functions/`.
- Raycast reads `apps/raycast/` from the checkout path. Add this directory one time on each
  machine. Go to Raycast > Settings > Extensions > Script Commands > Add Directories.

## Add an app

1. Create `apps/<name>/default.nix`. Use the name of the formula or the cask as the name of
   the directory. Declare `options.dotfiles.apps.<name>.enable` with no default.
2. Under `config = lib.mkIf ...`, declare the parts of the app:
   - `dotfiles.provided.formulae`, `dotfiles.provided.casks` or `dotfiles.provided.mas` for
     the install.
   - `dotfiles.links` for the configuration files.
   - `dotfiles.shell.aliases.<name>` or `dotfiles.shell.env.<name>` for the shell
     integration.
3. Put the configuration files and `aliases.zsh` in the same directory.
4. Enter `git add apps/<name>`. `apps/default.nix` imports each directory, but the evaluation
   sees only the files that git tracks.
5. Set `dotfiles.apps.<name>.enable` in each profile. If a profile does not set it,
   `task check` fails.

To give configuration to an app that has only an install, put the file in the directory of
the app and add its link to `default.nix`. The profiles do not change.
