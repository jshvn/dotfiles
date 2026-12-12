{
  description = "jshvn dotfiles: one nix-darwin configuration per laptop";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/nix-darwin-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nix-darwin,
      home-manager,
    }:
    let
      lib = nixpkgs.lib;
      # the <name> of each <name>.nix in a directory; any other file there (a README.md) is not a module
      nixFiles =
        dir:
        map (lib.removeSuffix ".nix") (
          builtins.filter (lib.hasSuffix ".nix") (builtins.attrNames (builtins.readDir dir))
        );
      # machines/<name>.nix is the whole list: one file per physical laptop, chosen explicitly
      # at switch time (`darwin-rebuild switch --flake .#lerasium`), never inferred from the hostname
      names = nixFiles ./machines;
      # profiles/<name>/ is one directory per profile: its default.nix and the files it links
      profiles = builtins.attrNames (
        lib.filterAttrs (_: type: type == "directory") (builtins.readDir ./profiles)
      );
      # the file name is the name the laptop answers to on the network
      mkDarwin =
        name:
        nix-darwin.lib.darwinSystem {
          modules = [
            home-manager.darwinModules.home-manager
            ./modules
            ./machines/${name}.nix
            {
              networking = lib.genAttrs [ "hostName" "computerName" "localHostName" ] (_: name);
              # the commit the switch was built from, in darwin-version.json, where the MOTD
              # compares it with the checkout
              system.configurationRevision = self.rev or self.dirtyRev or null;
            }
          ];
        };
      # a profile no machine file imports yet (work, until that laptop's name is known) is still
      # evaluated under a synthetic machine, so it cannot rot
      mkProfileCheck =
        name:
        nix-darwin.lib.darwinSystem {
          modules = [
            home-manager.darwinModules.home-manager
            ./modules
            ./profiles/${name}
            {
              networking.hostName = "profile-${name}";
              nixpkgs.hostPlatform = "aarch64-darwin";
            }
          ];
        };
      linux = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      # the evaluated declaration every read task consumes
      shape = import ./tasks/shape.nix;
    in
    {
      darwinConfigurations = lib.genAttrs names mkDarwin;
      # `nix eval --json .#lib.shape.<machine>`, the Taskfile's EVAL
      lib.shape = lib.mapAttrs (_: host: shape host.config) self.darwinConfigurations;
      formatter = lib.genAttrs linux (system: nixpkgs.legacyPackages.${system}.nixfmt-tree);
      # a Mac's closure builds only on a Mac; forcing the full evaluation here means an option
      # typo, an unaccounted flag or a failed assertion fails `nix flake check` on a Linux runner.
      # The shape is forced too, for each machine and each profile, because every read task
      # consumes all of it.
      checks = lib.genAttrs linux (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        lib.mapAttrs' (
          name: host:
          lib.nameValuePair "darwin-${name}" (
            pkgs.runCommand "dotfiles-eval-${name}" { } ''
              echo ${builtins.unsafeDiscardStringContext host.config.system.build.toplevel.drvPath} > $out
              echo ${builtins.hashString "sha256" (builtins.toJSON (shape host.config))} >> $out
            ''
          )
        ) (self.darwinConfigurations // lib.genAttrs profiles mkProfileCheck)
      );
    };
}
