#!/bin/zsh

# =============================================================================
# apps/zsh/functions/functionlist.zsh -- enumerate dotfiles functions
#
# Purpose:      List every function the dotfiles define for the prompt: the
#               ones at the top of apps/zsh/functions/ (excluding itself)
#               and the ones in the files linked into aliases.d, which an
#               app or a System Settings concern owns. Pretty-print them
#               sorted by name with highlight under a Dotfiles header.
#               Private functions (a leading underscore, and the primitives
#               in helpers/) are out of scope -- nothing calls them from a
#               prompt.
# Depends on:   $DOTFILEDIR, $DOTFILES_STATE/aliases.d, highlight, tput,
#               grep, awk, sort.
# Side effects: stdout only.
# =============================================================================

function functionlist() {
    local -a files=("${DOTFILEDIR}/apps/zsh/functions/"*.zsh(.N) "${DOTFILES_STATE}/aliases.d/"*.zsh(-.N))
    echo "$(tput setaf 3)── Dotfiles ──$(tput sgr0)"
    # One highlight for the whole list: given no input it still prints a line.
    grep -hE '^[[:space:]]*function[[:space:]]+[^_]' ${files:#*/functionlist.zsh} \
        | awk '{$1=$1};1' | sort | highlight --syntax=bash
}
