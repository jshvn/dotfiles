# machines

Each physical laptop has one `.nix` file. The file has the name of the laptop. A machine file
contains only the data that a profile cannot contain. This data is the platform of the laptop,
and the path of the clone when it is not `~/Git/personal/dotfiles`. The profile that the file
imports supplies all other configuration.

```nix
{
  imports = [ ../profiles/personal ];
  nixpkgs.hostPlatform = "aarch64-darwin";
  # only when the clone is not at the default path
  # dotfiles.checkout = "/Users/josh/src/dotfiles";
}
```

`flake.nix` reads this directory. Each `<name>.nix` file becomes
`darwinConfigurations.<name>`. `flake.nix` sets `<name>` as the `hostName`, `computerName` and
`localHostName` of that configuration. `task check` evaluates each one.

You must select the machine explicitly. `task setup -- <name>` writes the name to
`$XDG_STATE_HOME/dotfiles/machine`. Each task reads that file. No part of this repository gets
the machine name from the live hostname.

## The agent signing key

A laptop can also have a `<name>.pub` file. This file contains the public half of the key that
agents sign commits with on that laptop. The private half is in the Secure Enclave of the
laptop and cannot be copied.

- Each line is `<type> <key>`. A comment after the key is permitted. Blank lines and lines
  that start with `#` are ignored.
- Each line is one trusted key. Every laptop trusts all the keys as `agent@<name>`.
- When you replace a key, add the new key as a second line. Do not remove the old line: it
  verifies the old commits.
- A laptop without this file has no recorded agent key. No laptop trusts its agents'
  signatures, and `task validate` does not check its keys.

To make the key, do the procedure in "By hand, once" in `docs/MACHINES.md`.

## Add a machine

1. Create `machines/<name>.nix` from the example above.
2. On the laptop, enter `uname -m`. Use the output to set `nixpkgs.hostPlatform`:
   - For `arm64`, set `aarch64-darwin`.
   - For `x86_64`, set `x86_64-darwin`.
3. Enter `git add machines/<name>.nix`.
4. Enter `task check`.
5. On the laptop, do the procedure in "Install" in the root README. Use `<name>` as the
   machine.
6. Describe the machine in `docs/MACHINES.md`.

The file name is the hostname. To change the hostname of a machine, rename this file. Then
enter `task setup -- <new-name>` and `task install`.
