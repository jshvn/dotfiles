#!/bin/zsh

# =============================================================================
# apps/zsh/theme.zsh -- prompt + man-page + grc colour setup
#
# Purpose:      Start the Starship prompt (apps/starship/starship.toml); set
#               man + grc colours.
# Depends on:   starship, grc on PATH; ~/.config/starship.toml (linked
#               by the switch); XDG_CONFIG_HOME, XDG_CACHE_HOME (.zshenv).
# Side effects: unsets LS_COLORS; exports STARSHIP_CONFIG, STARSHIP_CACHE;
#               sets PROMPT, RPROMPT and Starship's precmd/preexec hooks;
#               redefines man() with LESS_TERMCAP_* colour env; aliases
#               supported commands through `grc --colour=auto`.
# =============================================================================

unset LS_COLORS

# Starship ignores XDG_CONFIG_HOME and XDG_CACHE_HOME; these point it at them.
export STARSHIP_CONFIG="$XDG_CONFIG_HOME/starship.toml"
export STARSHIP_CACHE="$XDG_CACHE_HOME/starship"

if (( $+commands[starship] )); then
  eval "$(starship init zsh)"
else
  echo "$(tput setaf 3)Warning: starship not found. Run 'task install' to complete setup.$(tput sgr0)" >&2
fi

# Colourise man pages. LESS_TERMCAP_* reference:
# https://unix.stackexchange.com/questions/108699
# `command env`, not `env`: on a reload the grc alias below exists when this body is parsed, and
# man run through grc sees a pipe and drops its pager. Standout (search hits, the status line)
# stays the terminal's reverse video: Merino Deep's yellow and blue are one luminance, so the
# palette has no readable pair for it.
man() {
  command env \
    LESS_TERMCAP_mb=$(printf "\e[1;34m") \
    LESS_TERMCAP_md=$(printf "\e[1;34m") \
    LESS_TERMCAP_me=$(printf "\e[0m") \
    LESS_TERMCAP_ue=$(printf "\e[0m") \
    LESS_TERMCAP_us=$(printf "\e[1;32m") \
    man "$@"
}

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
