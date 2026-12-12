# =============================================================================
# apps/go/env.zsh -- login-shell environment for Go
#
# Purpose:      Keep Go's workspace (the module cache and installed binaries)
#               under XDG_DATA_HOME; go writes ~/go otherwise. Linked into
#               $XDG_STATE_HOME/dotfiles/env.d/ by the switch when the app is
#               on, and sourced from there by apps/zsh/.zprofile.
# Depends on:   go (apps/go/default.nix); XDG_DATA_HOME (.zshenv).
# Side effects: exports GOPATH.
# =============================================================================

export GOPATH="$XDG_DATA_HOME/go"
