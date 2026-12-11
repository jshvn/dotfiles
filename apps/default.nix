# Applications: everything installed is one, and each has one directory, owning the install, the
# config files, the shell integration and any system setting that exists only for that app. Every
# directory here is imported. An optional app declares dotfiles.apps.<name>.enable with no
# default, so a profile must say yes or no. A base app (apps/zsh/, the tasks or every profile's
# identity uses it) declares no option and is always on.
{ lib, ... }:
{
  imports = map (name: ./. + "/${name}") (
    builtins.attrNames (lib.filterAttrs (_: type: type == "directory") (builtins.readDir ./.))
  );
}
