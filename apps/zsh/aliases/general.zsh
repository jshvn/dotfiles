#!/bin/zsh

# =============================================================================
# apps/zsh/aliases/general.zsh -- catch-all interactive shell aliases
#
# Purpose:      Reload, env inspection, PATH pretty-print, repo navigation,
#               long directory listing and history with colours.
# Depends on:   highlight, omz_history, HIST_STAMPS
#               (apps/zsh/.zshrc).
# Side effects: defines aliases reload, path, dotfiles, perms,
#               ll, lastinstalled, history.
# =============================================================================

alias reload='source "$ZDOTDIR"/.zshrc'
alias path='echo -e ${PATH//:/\\n} | highlight --syntax=bash'
alias dotfiles='cd "$DOTFILEDIR"'
alias perms='permissions'

alias ll='ls -alh'

# /var/db/.AppleSetupDone is touched when macOS finishes initial setup.
alias lastinstalled="ls -l /var/db/.AppleSetupDone"

alias history='omz_history -t "$HIST_STAMPS" | highlight --syntax=bash'
