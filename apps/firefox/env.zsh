# =============================================================================
# apps/firefox/env.zsh -- login-shell environment for Firefox
#
# Purpose:      Hand the URLs that shell tools open to the default browser
#               through LaunchServices. A browser started as a tool's own child
#               runs under the terminal's privacy permissions, and a terminal
#               without access to Firefox's data gets "Profile Missing". Linked
#               into $XDG_STATE_HOME/dotfiles/env.d/ by the switch when the app
#               is on, and sourced from there by apps/zsh/.zprofile.
# Depends on:   Firefox as the default web browser (docs/MACHINES.md).
# Side effects: exports BROWSER.
# =============================================================================

export BROWSER="open"
