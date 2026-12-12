# =============================================================================
# apps/highlight/env.zsh -- login-shell environment for highlight
#
# Purpose:      Give highlight its default options, so every caller (aliases,
#               functions, git aliases) gets the same output format and theme:
#               Merino Deep in 24-bit color, from merino-deep.theme beside this
#               file. Linked into $XDG_STATE_HOME/dotfiles/env.d/ by the switch
#               and sourced from there by apps/zsh/.zprofile.
# Depends on:   highlight (apps/highlight/default.nix); merino-deep.theme,
#               linked to ~/.config/highlight/ by the switch; XDG_CONFIG_HOME
#               (.zshenv).
# Side effects: exports HIGHLIGHT_OPTIONS.
# =============================================================================

export HIGHLIGHT_OPTIONS="--out-format=truecolor --style=$XDG_CONFIG_HOME/highlight/merino-deep.theme"
