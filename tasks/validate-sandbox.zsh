#!/bin/zsh

# =============================================================================
# tasks/validate-sandbox.zsh -- what every test of a read-back shares
#
# Purpose:      Sourced by each validate.test.zsh. Off a Mac it skips the
#               test. On one it makes a sandbox home, checkout and state, with
#               fakes first on PATH: defaults, which answers from files in the
#               sandbox, and quiet ones for what the shared sections of
#               tasks/validate.zsh ask the Mac (brew, dscl, scutil,
#               networksetup). Each run has HOME, the XDG directories and
#               ZDOTDIR in the sandbox, so it is fast and reads neither the
#               caller's files nor the Mac's settings; what validate names by
#               absolute path (/etc, the Nix profile, /Applications, the
#               firewall) stays real and is only read. A test writes its data
#               and the fakes its owner reads, then runs the real validate on
#               the base declaration with a jq filter applied: fake,
#               declaration, validate, expect, finish.
# Depends on:   DOTFILEDIR env var (exported by Taskfile.yml); macOS (validate
#               reads PlistBuddy); tasks/validate.zsh; tasks/messages.zsh; jq.
# Side effects: creates a sandbox under mktemp -d, removed via trap; puts its
#               bin/ first on PATH and exports SANDBOX.
# =============================================================================

: "${DOTFILEDIR:?DOTFILEDIR must be set (run via task test)}"
source "${DOTFILEDIR}/tasks/messages.zsh"

if [[ "$OSTYPE" != darwin* ]]; then
  info "${${ZSH_ARGZERO:A}#${DOTFILEDIR:A}/}: skipped, it reads macOS defaults"
  exit 0
fi

typeset -i failures=0
out=""
sandbox=$(mktemp -d "${TMPDIR:-/tmp}/validate-test.XXXXXX")
trap 'rm -rf "$sandbox"' EXIT INT TERM
home="$sandbox/home" checkout="$sandbox/checkout"
state="$home/.local/state/dotfiles"
mkdir -p "$sandbox"/{bin,plist,read} "$checkout" "$state"
export SANDBOX="$sandbox"
PATH="$sandbox/bin:$PATH"

# fake NAME BODY: a command on the sandbox's PATH that runs BODY with sh
fake() {
  print -rl -- '#!/bin/sh' "$2" > "$sandbox/bin/$1"
  chmod +x "$sandbox/bin/$1"
}

# defaults: export serves $SANDBOX/plist/<domain>.plist, to stdout or to the file named, and
# read serves $SANDBOX/read/<domain>/<key>; a domain or key with no file is unset
fake defaults '[ "$1" = -currentHost ] && shift
case "$1" in
  export)
    [ -f "$SANDBOX/plist/$2.plist" ] || exit 1
    if [ "$3" = - ]; then cat "$SANDBOX/plist/$2.plist"; else cp "$SANDBOX/plist/$2.plist" "$3"; fi ;;
  read) [ -f "$SANDBOX/read/$2/$3" ] && cat "$SANDBOX/read/$2/$3" || exit 1 ;;
  *) exit 1 ;;
esac'
# the rest of what the shared sections ask the Mac, answered with nothing and success: validate
# pipes dscl under pipefail, so a fake that fails ends the run. A test that reads one of them
# back writes its own.
for cmd in brew dscl scutil networksetup; do fake "$cmd" 'exit 0'; done

# the base declaration: every path the contract reads, every switch off, no read-back registered
base=$(jq -n --arg checkout "$checkout" '{
  dotfiles: {
    checkout: $checkout, profile: "none", links: {}, validate: {},
    apps: {
      "claude-code": {enable: false}, "lumo-code": {enable: false}, firefox: {enable: false},
      nextdns: {enable: false}, raycast: {enable: false, freeCmdSpace: false}, rex: {enable: false},
      terminal: {enable: false}},
    system: {display: false, input: false, security: false}},
  names: {ComputerName: "smoke", HostName: "smoke", LocalHostName: "smoke"},
  dns: [], services: [], etc: [], homeText: {},
  zshenv: "", loginShell: "/bin/zsh", nixPackage: "/nix/store/smoke-nix-0", currentHost: {},
  defaults: {dock: {}, CustomSystemPreferences: {}, CustomUserPreferences: {}},
  casks: [], brewfile: ""}')

# declaration [FILTER]: the base declaration with the jq FILTER applied
declaration() { jq "${1:-.}" <<< "$base"; }

# validate DECLARATION [VAR=VALUE...]: run the real validate on it, with HOME, the XDG
# directories and ZDOTDIR in the sandbox home unless a VAR names another; its output, stdout and
# stderr, is $out
validate() {
  local declaration=$1
  shift
  out=$(env HOME="$home" XDG_CONFIG_HOME="$home/.config" XDG_DATA_HOME="$home/.local/share" \
    XDG_STATE_HOME="$home/.local/state" XDG_CACHE_HOME="$home/.cache" ZDOTDIR="$home/.config/zsh" \
    DOTFILES_STATE="$state" "$@" zsh "$DOTFILEDIR/tasks/validate.zsh" <<< "$declaration" 2>&1) || true
}

# expect NAME PATTERN [absent]: the pattern is in validate's output, or with absent, is not
expect() {
  local found=0 want=1
  grep -qE -- "$2" <<< "$out" && found=1
  [[ "${3:-}" == absent ]] && want=0
  if (( found == want )); then
    check "validate.$1"
  else
    cross "validate.$1: expected /$2/ ${3:-present}"
    failures+=1
  fi
}

# finish: on a failure, the last run's output, indented; exits with the number of failures
finish() {
  (( failures == 0 )) || print -r -- "$out" | sed 's/^/      /'
  exit $failures
}
