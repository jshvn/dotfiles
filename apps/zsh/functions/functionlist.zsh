#!/bin/zsh

# =============================================================================
# apps/zsh/functions/functionlist.zsh -- enumerate dotfiles functions
#
# Purpose:      List every function the dotfiles define for the prompt: the
#               ones at the top of apps/zsh/functions/ (excluding itself)
#               and the ones in the files linked into aliases.d, which an
#               app or a System Settings concern owns. Pretty-print with
#               highlight under a Dotfiles header. Private functions (a
#               leading underscore, and the primitives in helpers/) are out
#               of scope -- nothing calls them from a prompt.
# Depends on:   $DOTFILEDIR, $DOTFILES_STATE/aliases.d, highlight, tput,
#               grep, awk.
# Side effects: stdout only.
# =============================================================================

function functionlist() {
    echo "$(tput setaf 3)── Dotfiles ──$(tput sgr0)"
    for file in "${DOTFILEDIR}/apps/zsh/functions/"*.zsh(.N) \
                "${DOTFILES_STATE}/aliases.d/"*.zsh(-.N)
    do
        if [[ ${file:t} != "functionlist.zsh" ]]; then
            grep -E '^[[:space:]]*function[[:space:]]+[^_]' "$file" | awk '{$1=$1};1' | highlight --syntax=bash
        fi
    done
}
