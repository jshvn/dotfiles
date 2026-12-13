# Lumo Code (Proton's coding agent, the `lumo` CLI): the LUMO_HOME export that keeps its config,
# sessions and keys out of ~/.lumo, ~/.local/bin on PATH, where Proton's installer puts the
# binary, and the alias that starts it in yolo mode.
# ponytail: nothing here installs `lumo`. Proton's docs name the formula protonmail/lumo/lumo, and
# that tap is not published, so each Mac runs Proton's installer by hand, once, and `lumo update`
# moves the version. validate.zsh, beside this file, makes `task validate` cross on a Mac without
# the binary. Upgrade path, when the tap exists: dotfiles.provided.formulae =
# [ "protonmail/lumo/lumo" ], and the PATH line in env.zsh and validate.zsh, with its
# registration, go.
{ config, lib, ... }:
{
  options.dotfiles.apps.lumo-code.enable = lib.mkOption { type = lib.types.bool; };

  config = lib.mkIf config.dotfiles.apps.lumo-code.enable {
    dotfiles.shell.env.lumo-code = "apps/lumo-code/env.zsh";
    dotfiles.shell.aliases.lumo-code = "apps/lumo-code/aliases.zsh";
    dotfiles.validate.lumo-code = "apps/lumo-code/validate.zsh";
  };
}
