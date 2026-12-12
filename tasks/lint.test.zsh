#!/usr/bin/env zsh

# =============================================================================
# tasks/lint.test.zsh -- smoke test for tasks/lint.zsh
#
# Purpose:      Run the real lint over a small git tree. First with nothing
#               wrong in it, which must pass: it holds an owner's read-back,
#               sourced and named in its default.nix. Then with each rule
#               broken once: a .zsh under profiles/ and a .sh that do not
#               parse, a script without set -euo pipefail, an owner's env.zsh
#               its default.nix does not name, a missing banner, a Homebrew
#               prefix in a config file with no extension, the three ways to
#               write an XDG path, each way to use `path` as a variable, an
#               emoji in markdown, an attribution trailer, and (on a Mac) a
#               .swift that does not typecheck. Each must cross, and the form
#               each rule lets through, written beside it, must not: a
#               comment, an annotated line, markdown for the prefix, the
#               variable's default, the PATH array and the word path in a
#               string, the check mark, an ignored file, a binary file.
# Depends on:   DOTFILEDIR env var (exported by Taskfile.yml); tasks/lint.zsh;
#               tasks/messages.zsh; git; ggrep; on a Mac, swiftc.
# Side effects: creates a sandbox under mktemp -d, removed via trap.
# =============================================================================

set -euo pipefail

: "${DOTFILEDIR:?DOTFILEDIR must be set (run via task test)}"
source "${DOTFILEDIR}/tasks/messages.zsh"

typeset -i failures=0
sandbox=$(mktemp -d "${TMPDIR:-/tmp}/lint-test.XXXXXX")
trap 'rm -rf "$sandbox"' EXIT INT TERM
mkdir -p "$sandbox"/{tasks,apps/a,apps/b,apps/zsh,profiles/p,system/d,docs,ignored}
cp "$DOTFILEDIR/tasks/lint.zsh" "$DOTFILEDIR/tasks/messages.zsh" "$sandbox/tasks/"
git -C "$sandbox" init -q
print -r -- 'ignored/' > "$sandbox/.gitignore"

banner='# Purpose:      fixture
# Depends on:   nothing
# Side effects: none'
# put FILE LINE...: write a sandbox file; add FILE LINE: append one line to it. A line that
# breaks a rule is added on a line of its own here, so this file can carry the annotation
# that lets its own text through the lint.
put() { local f="$sandbox/$1"; shift; print -rl -- "$@" > "$f" }
add() { print -r -- "$2" >> "$sandbox/$1" }
# expect NAME PATTERN [absent]: the pattern is in lint's output, or with absent, is not
expect() {
  local found=0 want=1
  grep -qE -- "$2" <<< "$out" && found=1
  [[ "${3:-}" == absent ]] && want=0
  if (( found == want )); then
    check "lint.$1"
  else
    cross "lint.$1: expected /$2/ ${3:-present}"
    failures+=1
  fi
}

# --- a tree with nothing wrong in it passes --------------------------------------
put tasks/good.zsh '#!/bin/zsh' "$banner" 'set -euo pipefail' 'print ok'
put system/d/good.swift 'let x: Int = 1' 'print(x)'
# an owner's read-back is sourced, and its default.nix names it and the shell files below
put apps/a/validate.zsh "$banner" 'check fixture'
put apps/a/default.nix '{' '  dotfiles.validate.a = "apps/a/validate.zsh";' \
  '  dotfiles.shell.aliases.a = "apps/a/aliases.zsh";' '  dotfiles.shell.env.a = "apps/a/env.zsh";' '}'
rc=0
out=$(zsh "$sandbox/tasks/lint.zsh" 2>&1) || rc=$?
if (( rc == 0 )); then
  check "lint.clean-tree"
else
  cross "lint.clean-tree: exit $rc on a tree with nothing wrong"
  print -r -- "$out" | sed 's/^/      /'
  failures+=1
fi

# --- each rule broken once, beside the form it lets through ----------------------
broken='if then fi ('
put profiles/p/hook.zsh "$broken"
put tasks/broken.sh "$broken"
put ignored/broken.zsh "$broken"
put tasks/run.zsh "$banner" 'print no set'
put apps/a/aliases.zsh "$banner" 'alias x=y'
put apps/a/env.zsh 'export X=1'
put apps/zsh/x.test.zsh "$banner" 'print no set'
put apps/b/env.zsh "$banner" 'export B=1'
put apps/b/default.nix '{ }'
put system/d/bad.swift 'let x: Int = "not a number"'

add apps/a/config 'pager = /opt/homebrew/bin/delta' # lint-allow: hardcoded-prefix
add apps/a/config '# prose about /usr/local' # lint-allow: hardcoded-prefix
add apps/a/config 'x = /usr/local/bin/y # lint-allow: hardcoded-prefix'
add docs/notes.md 'Homebrew lives in /opt/homebrew.' # lint-allow: hardcoded-prefix

put tasks/x.zsh '#!/bin/zsh' "$banner" 'set -euo pipefail' # lines 1 to 5
add tasks/x.zsh 'cat "${HOME}/.cache/a"' # lint-allow: hardcoded-xdg
add tasks/x.zsh 'cat "$HOME"/.config/b' # lint-allow: hardcoded-xdg
add tasks/x.zsh 'cat /Users/someone/.local/state/c' # lint-allow: hardcoded-xdg
add tasks/x.zsh 'd="${XDG_CACHE_HOME:-$HOME/.cache}"'
add tasks/x.zsh 'path=/tmp/x' # lint-allow: path-variable
add tasks/x.zsh 'for path in a b; do :; done'
add tasks/x.zsh 'read -r path < /dev/null || true'
add tasks/x.zsh 'path=(/a $path)'
add tasks/x.zsh 'typeset -U path'
add tasks/x.zsh 'tool --path=/tmp/x'
add tasks/x.zsh "alias path='print \$PATH'"
add tasks/x.zsh 'f() { local path; }' # lint-allow: path-variable
add tasks/x.zsh 'path+=/x' # lint-allow: path-variable
add tasks/x.zsh 'while IFS= read -r -d "" path; do :; done < /dev/null' # lint-allow: path-variable
add tasks/x.zsh 'for a path in 1 2; do :; done'
add tasks/x.zsh 'awk -v path="$d" "BEGIN { print path }"'
add tasks/x.zsh 'print "path=$PATH"'
add tasks/x.zsh 'print "could not read the path of $f"'
add tasks/x.zsh 'print "no entry for path in $f"'

# as bytes, so this file holds no emoji and the locale does not matter: U+1F680, U+272D, U+2713
rocket=$(printf '\xf0\x9f\x9a\x80') star=$(printf '\xe2\x9c\xad') tick=$(printf '\xe2\x9c\x93')
add apps/a/notes.md "shipped $rocket"
add apps/a/notes.md "done $tick"
# the trailer in two pieces, so this file does not hold the line the rule forbids
add apps/a/notes.md "Co-Authored-""By: Claude <claude@example.com>"
add apps/a/prompt.toml "s = '$star' # lint-allow: emoji"
add apps/a/prompt.toml "t = '$star'"
# a binary file that happens to hold the rocket's bytes
printf '\0\xf0\x9f\x9a\x80\0\n' > "$sandbox/apps/a/icon.png"

rc=0
out=$(zsh "$sandbox/tasks/lint.zsh" 2>&1) || rc=$?
if (( rc != 0 )); then
  check "lint.broken-tree-fails"
else
  cross "lint.broken-tree-fails: exit 0 on a tree that breaks every rule"
  failures+=1
fi
expect parse-zsh-anywhere 'profiles/p/hook\.zsh: does not parse'
expect parse-sh 'tasks/broken\.sh: does not parse'
expect ignored-file 'ignored/broken\.zsh' absent
expect script-without-set 'tasks/run\.zsh: script without set -euo pipefail'
expect sourced-without-set 'apps/a/aliases\.zsh: script without' absent
expect test-is-script 'apps/zsh/x\.test\.zsh: script without set -euo pipefail'
expect fragment-sourced 'apps/a/validate\.zsh' absent
expect unregistered 'apps/b/env\.zsh: not named in apps/b/default\.nix'
expect banner "apps/a/env\.zsh: banner lacks '# Purpose:'"
expect prefix-in-config 'apps/a/config:1:'
expect prefix-comment 'apps/a/config:2:' absent
expect prefix-annotated 'apps/a/config:3:' absent
expect prefix-markdown 'docs/notes\.md' absent
expect xdg-braced 'tasks/x\.zsh:6:'
expect xdg-quoted-home 'tasks/x\.zsh:7:'
expect xdg-absolute 'tasks/x\.zsh:8:'
expect xdg-default 'tasks/x\.zsh:9:' absent
expect path-assigned 'tasks/x\.zsh:10:'
expect path-loop 'tasks/x\.zsh:11:'
expect path-read 'tasks/x\.zsh:12:'
expect path-array-flag-alias 'tasks/x\.zsh:1[3456]:' absent
expect path-local 'tasks/x\.zsh:17:'
expect path-appended 'tasks/x\.zsh:18:'
expect path-read-after-flags 'tasks/x\.zsh:19:'
expect path-loop-second-name 'tasks/x\.zsh:20:'
expect path-in-a-string 'tasks/x\.zsh:2[1234]:' absent
expect emoji 'apps/a/notes\.md:1:'
expect check-mark 'apps/a/notes\.md:2:' absent
expect attribution 'apps/a/notes\.md:3:'
expect emoji-annotated 'apps/a/prompt\.toml:1:' absent
expect emoji-dingbat 'apps/a/prompt\.toml:2:'
expect binary-file 'icon\.png' absent
if [[ "$OSTYPE" == darwin* ]]; then
  expect swift 'system/d/bad\.swift: does not typecheck'
  expect swift-good 'good\.swift' absent
fi

(( failures == 0 )) || print -r -- "$out" | sed 's/^/      /'
exit $failures
