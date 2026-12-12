# The evaluated declaration every read task consumes, as one JSON value: the Taskfile's EVAL is
# `nix eval --json .#lib.shape.<machine>`, piped to jq or to a script beside this file. flake.nix
# also applies it to every machine and every profile inside `nix flake check`, so an option read
# here that is renamed fails `task check`, not a task on a Mac. tasks/validate.zsh lists every
# path it reads and crosses on one that is missing.
c:
let
  u = c.system.primaryUser;
  home = c.home-manager.users.${u};
  # nix-darwin keeps removed defaults groups, such as alf, that throw when touched
  safe =
    x:
    let
      r = builtins.tryEval (builtins.deepSeq x x);
    in
    if r.success then r.value else "<error>";
in
{
  # the whole namespace: links, profile, apps, system
  dotfiles = c.dotfiles;
  # every defaults group; reading a renamed key prints a trace, so dock's expose-group-by-app
  # is dropped
  defaults = builtins.mapAttrs (_: safe) (
    c.system.defaults // { dock = removeAttrs c.system.defaults.dock [ "expose-group-by-app" ]; }
  );
  # the ByHost keys
  currentHost = home.targets.darwin.currentHostDefaults;
  loginShell = c.users.users.${u}.shell;
  # the generated Brewfile plus a `vscode` line per apps.vscode.vsix extension: an activation
  # step installs those, so they read back as declared, the cleanup keeps them and nothing
  # fetches them from the Marketplace
  brewfile =
    c.homebrew.brewfile
    + builtins.concatStringsSep "" (
      map (id: "vscode \"${id}\"\n") (
        builtins.attrNames (if c.dotfiles.apps.vscode.enable then c.dotfiles.apps.vscode.vsix else { })
      )
    );
  taps = c.homebrew.taps;
  casks = c.homebrew.casks;
  brewPrefix = c.homebrew.prefix;
  # the three names macOS keeps, by the name `scutil --get` takes
  names = {
    ComputerName = c.networking.computerName;
    HostName = c.networking.hostName;
    LocalHostName = c.networking.localHostName;
  };
  # the DNS servers, and the network services the switch sets them on
  dns = c.networking.dns;
  services = c.networking.knownNetworkServices;
  zshenv = c.environment.etc.zshenv.text;
  # every /etc file the switch links, by its path under /etc
  etc = map (f: f.target) (builtins.filter (f: f.enable) (builtins.attrValues c.environment.etc));
  # the home files home-manager writes from text, not links into the checkout: home-relative
  # path -> text
  homeText = builtins.listToAttrs (
    map (f: {
      name = f.target;
      value = f.text;
    }) (builtins.filter (f: f.enable && f.text != null) (builtins.attrValues home.home.file))
  );
  nixPackage = c.nix.package.outPath;
  displaySleep = c.power.sleep.display;
}
