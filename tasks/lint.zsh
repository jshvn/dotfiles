#!/bin/zsh

# =============================================================================
# tasks/lint.zsh -- static checks on the repo's sources
#
# Purpose:      The repo's rules for its sources, which are what git lists:
#               every file that is tracked, or new and not ignored. Every
#               .zsh parses (zsh -n) and every .sh parses (bash -n); every
#               .zsh that is run, not sourced, sets -euo pipefail; every
#               validate.zsh, aliases.zsh and env.zsh in apps/<x>/ or
#               system/<x>/ is named in apps/<x>/default.nix or
#               system/<x>/default.nix, beside it; every .zsh
#               carries the Purpose / Depends on / Side effects banner; every
#               .swift typechecks, on a Mac. Then the lines no
#               source may hold, each with the `# lint-allow: <tag>` that lets
#               one through: /opt/homebrew or /usr/local outside markdown
#               (hardcoded-prefix); in a .zsh, the path of an XDG directory
#               where its variable belongs (hardcoded-xdg) and `path` as a
#               variable name (path-variable); anywhere, an emoji (emoji) and
#               an AI attribution line. `task lint` checks the Nix formatting
#               (`nix fmt -- --ci`) and the menu (menu-drift) separately.
# Depends on:   zsh; bash; git; ggrep (GNU grep, built with PCRE); on a Mac,
#               swiftc (Xcode CLT); tasks/messages.zsh.
# Side effects: none.
# =============================================================================

set -euo pipefail

typeset -r HERE="${0:A:h}"
typeset -r ROOT="${HERE:h}"
source "$HERE/messages.zsh"
failed=0

# The sources: what git tracks, plus what is new and not ignored. A file is linted before its
# first commit, wherever it sits, and nothing git ignores is (a build's `result`, a clone kept
# under an ignored directory).
sources=()
for f in ${(f)"$(git -C "$ROOT" ls-files --cached --others --exclude-standard)"}; do
  [[ -f "$ROOT/$f" ]] && sources+=("$ROOT/$f")
done
if (( ! ${#sources} )); then
  cross "git lists no source under $ROOT"
  exit 1
fi
zsh_files=(${(M)sources:#*.zsh} ${(M)sources:#$ROOT/apps/zsh/.z*})
sh_files=(${(M)sources:#*.sh})
swift_files=(${(M)sources:#*.swift})

info "zsh -n"
for f in $zsh_files; do
  if ! zsh -n "$f" 2>/dev/null; then
    cross "${f#$ROOT/}: does not parse"
    failed=1
  fi
done
check "${#zsh_files} files parsed"

info "bash -n"
for f in $sh_files; do
  if ! bash -n "$f" 2>/dev/null; then
    cross "${f#$ROOT/}: does not parse"
    failed=1
  fi
done
check "${#sh_files} files parsed"

# a Mac only: the helpers import its frameworks, which a swiftc elsewhere does not have
if [[ "$OSTYPE" == darwin* ]]; then
  info "swiftc -typecheck"
  for f in $swift_files; do
    if ! swiftc -typecheck "$f" 2>/dev/null; then
      cross "${f#$ROOT/}: does not typecheck"
      failed=1
    fi
  done
  check "${#swift_files} files typechecked"
else
  info "swiftc -typecheck: not a Mac, ${#swift_files} files not checked"
fi

info "scripts set -euo pipefail"
# a script is every .zsh that is run, not sourced: sourced are apps/zsh/ (but not its tests), the aliases and env
# files the startup files source, an owner's validate.zsh and the sandbox the validate tests
# share, and tasks/messages.zsh
for f in $zsh_files; do
  [[ ${f:t} != *.test.zsh && ( "$f" == $ROOT/apps/zsh/* || ${f:t} == (aliases|env|messages).zsh
     || ( ${f:t} == validate.zsh && ${f:h:h} == $ROOT/(apps|system) )
     || "$f" == $ROOT/tasks/validate-sandbox.zsh ) ]] && continue
  if ! head -40 "$f" | ggrep -qE '^set -euo pipefail$'; then
    cross "${f#$ROOT/}: script without set -euo pipefail"
    failed=1
  fi
done

info "owner files registered by their owner"
# an owner's validate.zsh, aliases.zsh or env.zsh runs only where its default.nix registers it,
# and the evaluation never sees one that is not named
for f in $zsh_files; do
  rel=${f#$ROOT/}
  [[ $rel =~ '^((apps|system)/[^/]+)/(validate|aliases|env)\.zsh$' ]] || continue
  if ! grep -qF -- "$rel" "$ROOT/$match[1]/default.nix" 2>/dev/null; then
    cross "$rel: not named in $match[1]/default.nix, so the switch never registers it"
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

# forbid TITLE TAG PATTERN FILE...: a line of a FILE that matches PATTERN is a cross, unless it
# carries `lint-allow: TAG`. PATTERN is a PCRE read as bytes, so the locale does not change
# what it matches, and a binary file is not read. A TAG written `code:<tag>` also passes a
# comment line: prose, not code.
forbid() {
  local title=$1 tag=${2#code:} pattern=$3 hits rc=0
  local -i prose=0
  [[ $2 == code:* ]] && prose=1
  shift 3
  info "$title"
  hits=$(LC_ALL=C ggrep -HnIP -- "$pattern" "$@") || rc=$?
  if (( rc > 1 )); then
    cross "ggrep could not run this rule (exit $rc)"
    failed=1
    return 0
  fi
  (( prose )) && hits=$(LC_ALL=C ggrep -vE '^[^:]+:[0-9]+:[[:space:]]*#' <<< "$hits" || true)
  hits=$(LC_ALL=C ggrep -vF "lint-allow: $tag" <<< "$hits" || true)
  if [[ -n "$hits" ]]; then
    while IFS= read -r line; do
      cross "${line#$ROOT/}"
    done <<< "$hits"
    failed=1
  else
    check "none outside annotated lines"
  fi
}

# every source but markdown, which is prose throughout
forbid "no hardcoded Homebrew prefix" code:hardcoded-prefix \
  '/opt/homebrew|/usr/local' ${sources:#*.md} # lint-allow: hardcoded-prefix

# A zsh source names $XDG_CONFIG_HOME, $XDG_DATA_HOME, $XDG_STATE_HOME or $XDG_CACHE_HOME. The
# path itself is written only as the default a variable falls back to
# (${XDG_CACHE_HOME:-$HOME/.cache}), which the leading [^-] lets through.
forbid "XDG directories by variable" code:hardcoded-xdg \
  '(^|[^-])(\$HOME|\$\{HOME\}|~|/Users/[^/]+)"?/\.(config|cache|local/(share|state))' $zsh_files

# zsh ties the array `path` to $PATH: a scalar assigned or appended to it, a `local path`
# (which empties it), or a read or a loop that names its variable `path`, changes the PATH of
# everything the script runs next. `path=(...)` and `typeset -U path` are the array itself and
# pass; so do an alias or an awk variable called path, and the word inside a double-quoted
# string. A read or a for counts only where a command starts.
start='(?:^|[;|&({]|\b(?:do|then|else|while|until|if)\b)\s*(?:\w+=\S*\s+)*'
bare='(?<![\w$."-])path\b(?![\w=-])'
forms=(
  '(?<![\w$."-])(?<!alias\s)(?<!-v\s)path\+?=(?!\()'
  '\$\{path:?='
  '\blocal\s+(?:[^;|&#]*\s)?'$bare
  $start'read\s[^;|&<]*?'$bare
  $start'for\s+(?:\w+\s+)*path\s+(?:\w+\s+)*in\b'
)
forbid "path is never a variable name" code:path-variable ${(j:|:)forms} $zsh_files

# U+2600 to U+26FF, U+2702 to U+27B0 but for the check mark and the ballot X that
# tasks/messages.zsh prints (U+2713, U+2717), U+FE00 to U+FE0F and U+1F300 to U+1FAFF, each
# range as its UTF-8 bytes
forbid "no emojis" emoji \
  '\xE2[\x98-\x9B][\x80-\xBF]|\xE2\x9C[\x82-\x92\x94-\x96\x98-\xBF]|\xE2\x9D[\x80-\xBF]|\xE2\x9E[\x80-\xB0]|\xEF\xB8[\x80-\x8F]|\xF0\x9F[\x8C-\xAB]' $sources

# the trailer's name is in two pieces, so this file does not hold the line it forbids
forbid "no AI attribution" attribution \
  '(?i)(generated|written|created) by (claude|ai|copilot|chatgpt|gpt|anthropic)\b|\bai-generated|co-authored''-by:.*\b(claude|copilot|chatgpt|gpt|anthropic)\b|generated with \[?claude' $sources

exit $failed
