# =============================================================================
# apps/node/env.zsh -- login-shell environment for Node.js
#
# Purpose:      Keep npm's cache and the node REPL's history under the XDG
#               directories; they are ~/.npm and ~/.node_repl_history
#               otherwise. Linked into $XDG_STATE_HOME/dotfiles/env.d/ by the
#               switch when the app is on, and sourced from there by
#               apps/zsh/.zprofile.
# Depends on:   node (apps/node/default.nix); XDG_CACHE_HOME, XDG_STATE_HOME
#               (.zshenv).
# Side effects: exports NPM_CONFIG_CACHE, NODE_REPL_HISTORY.
# =============================================================================

export NPM_CONFIG_CACHE="$XDG_CACHE_HOME/npm"
export NODE_REPL_HISTORY="$XDG_STATE_HOME/node_repl_history"
