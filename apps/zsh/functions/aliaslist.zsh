#!/bin/zsh

# =============================================================================
# apps/zsh/functions/aliaslist.zsh -- enumerate dotfiles + system aliases
#
# Purpose:      List every alias the files linked into aliases.d define, then
#               every other alias in the shell; pretty-print with highlight
#               under a Dotfiles / System split header.
# Depends on:   $DOTFILES_STATE/aliases.d, highlight, tput.
# Side effects: stdout only.
# =============================================================================

function aliaslist() {    # aliaslist() lists all dotfiles and system aliases. ex: $ aliaslist
    local yellow=$(tput setaf 3) reset=$(tput sgr0) file
    # What the alias files define, read by sourcing them into a subshell that starts with no
    # aliases: one made in a loop or under an `if` counts, as it does in the live shell.
    local -a ours=(${(f)"$(
        unalias -m '*'
        for file in "${DOTFILES_STATE}/aliases.d/"*.zsh(-.N); do source "$file" >/dev/null 2>&1; done
        alias -L
    )"})
    local -a all=(${(f)"$(alias -L)"})

    echo "${yellow}── Dotfiles ──${reset}"
    print -rl -- $ours | highlight --syntax=bash

    # System aliases (excluding dotfiles aliases)
    echo "\n${yellow}── System ──${reset}"
    print -rl -- ${all:|ours} | highlight --syntax=bash
}
