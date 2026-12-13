# =============================================================================
# apps/zsh/validate.zsh -- read back the login shell and what it starts from
#
# Purpose:      Sourced by tasks/validate.zsh on every machine (default.nix
#               registers it: a base app). The XDG directories and ZDOTDIR
#               exist, /etc/zshenv holds its declared text, the account's
#               login shell is the declared zsh, and /etc/shells lists it.
# Depends on:   tasks/validate.zsh (j, check, fail, need); dscl; awk; grep.
# Side effects: none.
# =============================================================================

need .zshenv string || return 0
need .loginShell string || return 0
for dir in "${XDG_CONFIG_HOME:-$HOME/.config}" "${XDG_DATA_HOME:-$HOME/.local/share}" \
           "${XDG_STATE_HOME:-$HOME/.local/state}" "${XDG_CACHE_HOME:-$HOME/.cache}" \
           "${ZDOTDIR:-$HOME/.config/zsh}"; do
  if [[ -d "$dir" ]]; then check "dir $dir"; else fail "dir $dir missing"; fi
done
if [[ -f /etc/zshenv && "$(</etc/zshenv)" == "$(j .zshenv)" ]]; then
  check "/etc/zshenv matches environment.etc.zshenv"
else
  fail "/etc/zshenv differs from environment.etc.zshenv (nix-darwin writes it on the switch)"
fi
login_shell=$(j .loginShell)
have_shell=$(dscl . -read "/Users/$USER" UserShell 2>/dev/null | awk '{ print $2 }' || true)
if [[ "$have_shell" == "$login_shell" && -x "$login_shell" ]]; then
  check "login shell $login_shell"
else
  fail "login shell: expected $login_shell, got ${have_shell:-<unset>}"
fi
if grep -qxF "$login_shell" /etc/shells 2>/dev/null; then
  check "/etc/shells lists $login_shell"
else
  fail "/etc/shells does not list $login_shell"
fi
