#!/bin/zsh

# =============================================================================
# apps/grc/aliases.zsh -- colour the commands grc supports
#
# Purpose:      Run df, diff, dig, env, id, ifconfig, netstat, ping, ping6, ps
#               and uptime through grc, which colours their output on a
#               terminal and passes it through unchanged into a pipe. Linked
#               into $XDG_STATE_HOME/dotfiles/aliases.d/ by the switch and
#               sourced from there by apps/zsh/.zshrc.
# Depends on:   grc on PATH (apps/grc/default.nix).
# Side effects: aliases each of those commands that is on PATH to
#               `grc --colour=auto <its path>`.
# =============================================================================

if [[ "$TERM" != dumb ]] && (( $+commands[grc] )) ; then
  cmds=(
    df \
    diff \
    dig \
    env \
    id \
    ifconfig \
    netstat \
    ping \
    ping6 \
    ps \
    uptime \
  );

  for cmd in $cmds ; do
    if (( $+commands[$cmd] )) ; then
      # -p: the path, never the alias a reload finds already there
      alias $cmd="grc --colour=auto $(whence -p $cmd)"
    fi
  done

  unset cmds cmd
fi
