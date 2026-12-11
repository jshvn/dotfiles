#!/bin/zsh

# =============================================================================
# tasks/lint.zsh -- static checks on the zsh and Nix sources
#
# Purpose:      The repo's rules for its zsh sources: every .zsh parses
#               (zsh -n), every .zsh that is run, not sourced, sets -euo
#               pipefail, every .zsh carries the Purpose / Depends on / Side
#               effects banner, and no source hardcodes /opt/homebrew or
#               /usr/local outside a line marked
#               `# lint-allow: hardcoded-prefix`. `task lint` checks
#               the Nix formatting (`nix fmt -- --ci`) and the menu
#               (menu-drift) separately.
# Depends on:   zsh; ggrep (GNU grep); tasks/messages.zsh.
# Side effects: none.
# =============================================================================

set -euo pipefail

typeset -r HERE="${0:A:h}"
typeset -r ROOT="${HERE:h}"
source "$HERE/messages.zsh"
failed=0

zsh_files=("$ROOT"/*.zsh(.N) "$ROOT"/{apps,system,tasks}/**/*.zsh(.N) "$ROOT"/apps/zsh/.z*(.N))

info "zsh -n"
for f in $zsh_files; do
  if ! zsh -n "$f" 2>/dev/null; then
    cross "${f#$ROOT/}: does not parse"
    failed=1
  fi
done
check "${#zsh_files} files parsed"

info "scripts set -euo pipefail"
# a script is every .zsh that is run, not sourced: sourced are apps/zsh/, the aliases and env
# files the startup files source, and tasks/messages.zsh
for f in $zsh_files; do
  [[ "$f" == $ROOT/apps/zsh/* || ${f:t} == (aliases|env|messages).zsh ]] && continue
  if ! head -40 "$f" | ggrep -qE '^set -euo pipefail$'; then
    cross "${f#$ROOT/}: script without set -euo pipefail"
    failed=1
  fi
done

info "banner headers"
for f in $zsh_files; do
  head=$(head -40 "$f")
  for label in '# Purpose:' '# Depends on:' '# Side effects:'; do
    if ! ggrep -qF "$label" <<< "$head"; then
      cross "${f#$ROOT/}: banner lacks '$label'"
      failed=1
    fi
  done
done

info "no hardcoded Homebrew prefix"
# comment lines are prose, not paths
pattern='/opt/homebrew|/usr/local' # lint-allow: hardcoded-prefix
hits=$(ggrep -rnE "$pattern" "$ROOT" --include='*.nix' --include='*.zsh' --include='.z*' --include='Taskfile.yml' \
  | ggrep -vE '^[^:]+:[0-9]+:[[:space:]]*#' | ggrep -vF 'lint-allow: hardcoded-prefix' || true)
if [[ -n "$hits" ]]; then
  while IFS= read -r line; do
    cross "${line#$ROOT/}"
  done <<< "$hits"
  failed=1
else
  check "none outside annotated lines"
fi

exit $failed
