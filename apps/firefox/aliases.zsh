#!/bin/zsh

# =============================================================================
# apps/firefox/aliases.zsh -- start Firefox from the shell as its own app
#
# Purpose:      `firefox` and `firefox <url>` go through LaunchServices. The
#               cask's `firefox` command execs the binary as a child of the
#               terminal, so macOS applies the terminal's privacy permissions
#               to it, and a terminal without access to Firefox's data gets
#               "Profile Missing". Linked into
#               $XDG_STATE_HOME/dotfiles/aliases.d/ by the switch when the app
#               is on, and sourced from there by apps/zsh/.zshrc.
# Depends on:   the firefox cask at /Applications/Firefox.app.
# Side effects: defines alias `firefox`.
# =============================================================================

# ponytail: arguments are URLs and files only; a Firefox flag (-P, --headless)
# is taken by `open` and rejected. `command firefox <flag>` runs the binary, in
# a terminal macOS lets read Firefox's data.
alias firefox='open -a Firefox'
