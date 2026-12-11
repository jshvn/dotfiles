#!/bin/zsh

# =============================================================================
# apps/rex/aliases.zsh -- name the Rex session after the git repository
#
# Purpose:      Label the Rex session with the name of the repository the shell
#               is in, at shell start and on every cd. Linked into
#               $XDG_STATE_HOME/dotfiles/aliases.d/ by the switch when the app
#               is on, and sourced from there by apps/zsh/.zshrc.
# Depends on:   rex, git, add-zsh-hook.
# Side effects: renames the Rex session that holds this pane; registers a
#               chpwd hook.
# =============================================================================

# ponytail: the last cd in any pane names the whole session, and a label set by
# hand is overwritten. Rex 1.0.1 calls no rex.on handler from init.lua; when it
# does, a terminal.pwd_changed handler there is the upgrade path.
function _rex_name_session() {
    # Only a shell on a pane's terminal names the session. A shell a tool starts
    # (an agent's, a test's `zsh -lic exit`) has REX_BLOCK but no terminal.
    [[ -n "${REX_BLOCK:-}" && -t 1 ]] || return 0
    local common
    # The common dir is the main repository's .git from a worktree too.
    common=$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null) || return 0
    rex session rename "${${common%/.git}:t}" >/dev/null
}

autoload -Uz add-zsh-hook
add-zsh-hook chpwd _rex_name_session
_rex_name_session
