#!/bin/zsh

# =============================================================================
# apps/rex/aliases.zsh -- name the Rex session after where the shell is
#
# Purpose:      Label the Rex session at shell start and on every cd. Under
#               ~/Git the label is the path from there of the repository, or of
#               the directory when it is in no repository: personal/ai,
#               katoptra/ctan, katoptra. Anywhere else a repository gives its
#               directory name, and a plain directory leaves the label alone.
#               Linked into $XDG_STATE_HOME/dotfiles/aliases.d/ by the switch
#               when the app is on, and sourced from there by apps/zsh/.zshrc.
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
    local common dir name
    # A repository is named from its root, and the common dir is the main
    # repository's .git from a worktree too. git gives the path as the disk
    # spells it; :P does the same for a directory reached as ~/git.
    if common=$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null); then
        dir=${common%/.git}
    else
        dir=${PWD:P}
    fi
    if [[ "$dir" == "$HOME"/Git/* ]]; then
        name=${dir#"$HOME"/Git/}
    elif [[ -n "$common" ]]; then
        name=${dir:t}
    else
        return 0
    fi
    rex session rename "$name" >/dev/null
}

autoload -Uz add-zsh-hook
add-zsh-hook chpwd _rex_name_session
_rex_name_session
