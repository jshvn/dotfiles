#!/bin/zsh

# =============================================================================
# apps/container/aliases.zsh -- docker as a front for Apple container
#
# Purpose:      `docker` runs Apple `container` when docker itself is not
#               installed, passing every argument through untouched. With
#               docker installed, it tightens `docker ps` to three columns
#               and adds `docker <shell> <container>`, which opens a shell
#               inside a running container.
# Depends on:   container; docker when it is installed.
# Side effects: defines function docker, which shadows the `docker` command
#               in the interactive shell.
# =============================================================================

function docker() {    # docker() wraps docker: tidies 'ps' columns and adds '<shell> <container>'. ex: $ docker sh web
    if (( ! $+commands[docker] )) && (( $+commands[container] )); then
        command container "$@"
        return
    fi
    if [[ "$1" == "ps" ]]; then
        shift
        command docker ps --format "table {{.Names}}\t{{.Image}}\t{{.Status}}" "$@"
    elif [[ "$1" == "bash" || "$1" == "sh" || "$1" == "csh" || "$1" == "dash" || "$1" == "ksh" || "$1" == "tcsh" || "$1" == "zsh" ]]; then
        local shell="$1"
        shift
        if [[ -z "${1}" ]]; then
            echo "ERROR: No container specified"
            echo "Running containers:"
            docker ps --format "table {{.Names}}\t{{.Image}}\t{{.Status}}"
            return 1
        fi
        command docker exec -ti "$1" "/bin/$shell"
    else
        command docker "$@"
    fi
}
