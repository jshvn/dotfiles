# =============================================================================
# apps/starship/env.zsh -- login-shell environment for Starship
#
# Purpose:      Point Starship at the XDG directories; it ignores
#               XDG_CONFIG_HOME and XDG_CACHE_HOME. Linked into
#               $XDG_STATE_HOME/dotfiles/env.d/ by the switch and sourced from
#               there by apps/zsh/.zprofile, before apps/zsh/theme.zsh starts
#               the prompt.
# Depends on:   starship (apps/starship/default.nix); starship.toml, linked to
#               ~/.config/ by the switch; XDG_CONFIG_HOME, XDG_CACHE_HOME
#               (.zshenv).
# Side effects: exports STARSHIP_CONFIG, STARSHIP_CACHE.
# =============================================================================

export STARSHIP_CONFIG="$XDG_CONFIG_HOME/starship.toml"
export STARSHIP_CACHE="$XDG_CACHE_HOME/starship"
