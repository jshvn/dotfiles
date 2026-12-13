# macOS settings by System Settings concern, one directory each; every one beside this
# file is imported. Each declares its own dotfiles.system.<concern> switch, with no default: a
# profile sets every one true or false, or evaluation fails naming the concern. A typed
# nix-darwin option where one exists; CustomUserPreferences for a plain key it lacks; an
# activation script only where `defaults write` is the wrong tool.
{ lib, ... }:
{
  imports = map (name: ./. + "/${name}") (
    builtins.attrNames (lib.filterAttrs (_: type: type == "directory") (builtins.readDir ./.))
  );
}
