#!/bin/zsh

# =============================================================================
# apps/zsh/theme.zsh -- prompt + man-page colour setup
#
# Purpose:      Start the Starship prompt (apps/starship/starship.toml); set
#               man colours.
# Depends on:   starship on PATH; ~/.config/starship.toml (linked by the
#               switch).
# Side effects: unsets LS_COLORS; sets PROMPT, RPROMPT and Starship's
#               precmd/preexec hooks; redefines man() with LESS_TERMCAP_*
#               colour env.
# =============================================================================

unset LS_COLORS

if (( $+commands[starship] )); then
  eval "$(starship init zsh)"
else
  echo "$(tput setaf 3)Warning: starship not found. Run 'task install' to complete setup.$(tput sgr0)" >&2
fi

# Colourise man pages. LESS_TERMCAP_* reference:
# https://unix.stackexchange.com/questions/108699
# `command env`, not `env`: on a reload grc's alias for env exists when this body is parsed, and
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
