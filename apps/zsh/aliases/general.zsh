#!/bin/zsh

# =============================================================================
# apps/zsh/aliases/general.zsh -- catch-all interactive shell aliases
#
# Purpose:      Reload, env inspection, PATH pretty-print, repo navigation,
#               long directory listing, history with colours,
#               and the `t` shorthand for `task`.
# Depends on:   highlight, omz_history, HIST_STAMPS
#               (apps/zsh/.zshrc), task.
# Side effects: defines aliases reload, path, dotfiles, perms,
#               ll, lastinstalled, history, t.
# =============================================================================

alias reload='source "$ZDOTDIR"/.zshrc'
alias path='echo -e ${PATH//:/\\n} | highlight --syntax=bash'
alias dotfiles='cd "$DOTFILEDIR"'
alias perms='permissions'

alias ll='ls -alh'

# /var/db/.AppleSetupDone is touched when macOS finishes initial setup.
alias lastinstalled="ls -l /var/db/.AppleSetupDone"

alias history='omz_history -t "$HIST_STAMPS" | highlight --syntax=bash'
alias t='task'
