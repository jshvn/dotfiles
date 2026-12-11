#!/bin/zsh

# =============================================================================
# apps/ssh/aliases.zsh -- ssh host and key helpers
#
# Purpose:      sshlist prints the Host blocks of apps/ssh/config and of every
#               profile's ssh file (profiles/<name>/ssh), marking the one this
#               machine links (~/.ssh/profile). pubkey copies the named public
#               key from ~/.ssh/ to the macOS clipboard; with no argument it
#               lists the *.pub files there.
# Depends on:   $DOTFILEDIR, grep, sed, tput, pbcopy (macOS), highlight.
# Side effects: defines functions sshlist and pubkey; pubkey writes to the
#               clipboard.
# =============================================================================

function sshlist() {    # sshlist() lists configured SSH host blocks per profile. ex: $ sshlist
    local main_config="$DOTFILEDIR/apps/ssh/config"
    local active=""

    # :A follows home-manager's store link through to the checkout file
    [[ -L "$HOME/.ssh/profile" ]] && active="$HOME/.ssh/profile" && active=${active:A}

    echo "$(tput setaf 6)SSH Configurations:$(tput sgr0)"
    echo ""

    echo "$(tput setaf 3)── Main Config ──$(tput sgr0)"
    if [[ -f "$main_config" ]]; then
        grep -E "^Host " "$main_config" 2>/dev/null | sed 's/Host /  /'
    fi
    echo ""

    local f marker
    for f in "$DOTFILEDIR"/profiles/*/ssh(.N); do
        marker=""
        [[ "${f:A}" == "$active" ]] && marker=" $(tput setaf 2)(active)$(tput sgr0)"
        echo "$(tput setaf 3)── Profile: ${f:h:t}${marker} ──$(tput sgr0)"
        grep -E "^Host " "$f" 2>/dev/null | sed 's/Host /  /'
        echo ""
    done

    echo "$(tput setaf 8)Main config: $main_config$(tput sgr0)"
    [[ -n "$active" ]] && echo "$(tput setaf 8)Active profile: $active$(tput sgr0)"
}

function pubkey() {    # pubkey() copies ~/.ssh/<key>.pub to the clipboard (no arg lists keys). ex: $ pubkey id_ed25519.pub
    if [[ -z "${1}" ]]; then
        echo "ERROR: No key specified. The possible keys are:";
        local keylist=$(print -l ~/.ssh/*.pub(N))
        echo "$keylist" | highlight --syntax=bash
        return 1;
    fi
    if [[ ! -f ~/.ssh/"${1}" ]]; then
        echo "ERROR: key file not found: ~/.ssh/${1}" >&2
        return 1
    fi
    pbcopy < ~/.ssh/"${1}"
    echo '=> Public key copied to clipboard.'
}