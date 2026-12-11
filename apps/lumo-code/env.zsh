# =============================================================================
# apps/lumo-code/env.zsh -- login-shell environment for Lumo Code
#
# Purpose:      Point Lumo Code at XDG_CONFIG_HOME; it writes its config,
#               sessions and keys to ~/.lumo otherwise. Put ~/.local/bin, where
#               Proton's installer puts `lumo`, last on PATH, so nothing there
#               shadows Homebrew or macOS. Linked into
#               $XDG_STATE_HOME/dotfiles/env.d/ by the switch when the app is
#               on, and sourced from there by apps/zsh/.zprofile.
# Depends on:   `lumo` in ~/.local/bin, put there by Proton's installer.
# Side effects: exports LUMO_HOME; appends ~/.local/bin to PATH once.
# =============================================================================

export LUMO_HOME="$XDG_CONFIG_HOME/lumo"
[[ ":$PATH:" == *":$HOME/.local/bin:"* ]] || export PATH="$PATH:$HOME/.local/bin"
