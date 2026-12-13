#!/bin/zsh

# =============================================================================
# tasks/validate.zsh -- read the whole declared state back from the live system
#
# Purpose:      Nix activates state but never reads it back. This takes the
#               evaluated declaration (JSON on stdin, tasks/shape.nix through
#               `task validate`) and verifies, domain by domain, that the
#               machine matches it. Its own sections read back what no one
#               owner does: shell plumbing and every /etc file the switch
#               links, the Mac's names and DNS servers, every link and
#               generated home file and that aliases.d and env.d hold nothing
#               else, that a profile directory holds only its own files, every
#               Homebrew package and cask artifact, and every macOS default
#               (the DOMAIN table, dictionaries and lists, ByHost keys). Then
#               it sources every read-back an owner registers
#               (dotfiles.validate), each under its name, with the functions
#               and variables tasks/README.md lists. A path it reads that the
#               declaration lacks is a cross before anything is read back.
#               One check/cross line per item; exits 1 on any drift.
# Depends on:   jq; git; brew; defaults; dscl; PlistBuddy; plutil; scutil;
#               networksetup; tasks/messages.zsh; the read-backs
#               dotfiles.validate registers; DOTFILES_STATE env var (the
#               Taskfile's STATE); MACHINE env var (the selected machine name,
#               optional).
# Side effects: none (read-only; temp files for the Brewfile and the hotkeys,
#               and those a read-back makes, each removed).
# =============================================================================

set -euo pipefail

typeset -r HERE="${0:A:h}"
typeset -r ROOT="${HERE:h}"
source "$HERE/messages.zsh"
# read-only: brew must not update itself mid-check
export HOMEBREW_NO_AUTO_UPDATE=1

declared=$(cat)
if ! jq -e '.dotfiles | type == "object"' <<< "$declared" >/dev/null 2>&1; then
  cross "no declaration on stdin (expected the JSON task validate produces with nix eval)"
  exit 1
fi
j() { jq -r "$1" <<< "$declared"; }

# The contract with tasks/shape.nix: every path the sections below read, and its type. One that
# is missing or of another type is a cross here, so an option renamed in the declaration never
# turns a read-back into a loop over nothing or a block that does not run. A registered read-back
# checks a path beyond its registration with the same jq, through the need function below.
typeset -r NEED='def need(f; $want):
  (f | type) as $have | select($have != $want)
  | "\(path(f) | map(tostring) | join(".")) is \($have), not \($want)";'
broken=$(jq -r "$NEED"'
  need(.dotfiles.checkout; "string"), need(.dotfiles.profile; "string"),
  need(.dotfiles.links; "object"), need(.dotfiles.validate; "object"),
  need(.homeText; "object"), need(.etc; "array"),
  need(.zshenv; "string"), need(.loginShell; "string"), need(.nixPackage; "string"),
  need(.names; "object"), need(.dns; "array"), need(.services; "array"),
  need(.brewfile; "string"), need(.casks; "array"),
  need(.defaults; "object"), need(.defaults.dock; "object"),
  need(.defaults.CustomUserPreferences; "object"),
  need(.defaults.CustomSystemPreferences; "object"), need(.currentHost; "object")
' <<< "$declared" 2>&1) || broken+=$'\n'"jq could not read it"
if [[ -n "$broken" ]]; then
  for line in ${(f)broken}; do cross "declaration: $line"; done
  exit 1
fi

typeset -r CHECKOUT="$(j .dotfiles.checkout)"
typeset -r PROFILE="$(j .dotfiles.profile)"
typeset -r STATE="${DOTFILES_STATE:?DOTFILES_STATE must be set (run via task validate)}"
failed=0
fail() {
  cross "$1"
  failed=1
}

# need PATH TYPE: the declaration holds the jq PATH as TYPE; else a cross in the contract's
# words, and 1, so a read-back can stop there (`need .displaySleep number || return 0`)
need() {
  local broken line
  broken=$(jq -r --arg want "$2" "$NEED need($1; \$want)" <<< "$declared" 2>&1) ||
    broken+=$'\n'"jq could not read $1"
  [[ -n "$broken" ]] || return 0
  for line in ${(f)broken}; do fail "declaration: $line"; done
  return 1
}

# hotkey_off KEY LABEL: symbolic hotkey KEY is off. The hotkeys are written with -dict-add
# (apps/raycast/, system/input/) and exported on the first call, then read per entry. Only the
# bool false counts: PlistBuddy prints a string "0" as 0, and macOS keeps a string-typed hotkey on
hotkeys=""
hotkey_off() {
  local enabled
  if [[ -z "$hotkeys" ]]; then
    hotkeys=$(mktemp)
    defaults export com.apple.symbolichotkeys "$hotkeys" 2>/dev/null || true
  fi
  enabled=$(/usr/libexec/PlistBuddy -c "Print :AppleSymbolicHotKeys:${1}:enabled" "$hotkeys" 2>/dev/null || echo "<unset>")
  if [[ "$enabled" == false ]]; then
    check "$2 disabled"
  else
    fail "$2: expected disabled, got enabled='$enabled'"
  fi
}

# --- shell plumbing ----------------------------------------------------------
info "shell"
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
have_shell=$(dscl . -read "/Users/$USER" UserShell 2>/dev/null | awk '{ print $2 }')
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
# every /etc file the declaration writes is nix-darwin's link into the running generation
for etc in ${(f)"$(j '.etc[]')"}; do
  if [[ "$(readlink "/etc/$etc" 2>/dev/null)" == "/etc/static/$etc" ]]; then
    check "/etc/$etc -> /etc/static/$etc"
  else
    fail "/etc/$etc is not the switch's link to /etc/static/$etc (task install makes it)"
  fi
done
nix_package=$(j .nixPackage)
if [[ "$(readlink -f /nix/var/nix/profiles/default)" == "$nix_package" ]]; then
  check "default profile is nix.package (${nix_package#*-})"
else
  fail "default profile is not nix.package $nix_package (the switch sets it)"
fi
if [[ -r "$STATE/machine" ]]; then
  if [[ -z "${MACHINE:-}" || "$(<"$STATE/machine")" == "$MACHINE" ]]; then
    check "machine state file: $(<"$STATE/machine")"
  else
    fail "machine state file says '$(<"$STATE/machine")', validating '$MACHINE'"
  fi
else
  fail "machine state file missing (task setup -- <name>)"
fi

# --- the names macOS keeps, and the DNS servers of each network service ---------
info "network"
for name in ComputerName HostName LocalHostName; do
  want=$(j ".names.$name")
  have=$(scutil --get "$name" 2>/dev/null || echo "<unset>")
  if [[ "$have" == "$want" ]]; then check "$name = $want"; else fail "$name: expected '$want', got '$have'"; fi
done
dns=(${(f)"$(j '.dns[]')"})
if (( ${#dns} )); then
  have_services=$(networksetup -listallnetworkservices 2>/dev/null || true)
  found=0
  for service in ${(f)"$(j '.services[]')"}; do
    # a service this Mac lacks (no such adapter) is not drift: the switch skips it too
    grep -qxF -- "$service" <<< "$have_services" || continue
    found=1
    servers=(${(f)"$(networksetup -getdnsservers "$service" 2>/dev/null || true)"})
    if [[ "${servers[*]}" == "${dns[*]}" ]]; then
      check "dns: $service asks ${dns[*]}"
    else
      fail "dns: $service asks ${servers[*]:-nothing}, expected ${dns[*]} (task install sets it)"
    fi
  done
  (( found )) || fail "dns: this Mac has none of the declared network services ($(j '.services | join(", ")'))"
fi

# --- links: every registered link resolves to its source in the checkout -----
info "links"
registered=()
while IFS=$'\t' read -r target source; do
  [[ -n "$target" ]] || continue
  # not `path`: in zsh that is the array tied to $PATH
  link="$HOME/$target"
  registered+=("$link")
  want="$(readlink -f "$CHECKOUT/$source" 2>/dev/null || echo "$CHECKOUT/$source")"
  if [[ ! -e "$CHECKOUT/$source" ]]; then
    fail "~/$target -> $source: the checkout has no $source"
  elif [[ -L "$link" && "$(readlink -f "$link" 2>/dev/null)" == "$want" ]]; then
    check "~/$target -> $source"
  elif [[ -L "$link" ]]; then
    fail "~/$target -> $(readlink -f "$link" 2>/dev/null || readlink "$link"), expected $source"
  else
    fail "~/$target is not a symlink (expected -> $source)"
  fi
done < <(j '.dotfiles.links | to_entries[] | [.key, .value] | @tsv')
# a .zsh in aliases.d or env.d is sourced because it is there, so each one is a registered link
gates=("$STATE"/(aliases|env).d/*.zsh(N))
strays=(${gates:|registered})
if (( ${#strays} )); then
  for f in $strays; do fail "$f: not a registered link, and the shell sources what is there (remove it)"; done
else
  check "aliases.d and env.d hold registered links only"
fi
# the files home-manager writes from text, which are not links into the checkout
for target in ${(f)"$(j '.homeText | keys[]')"}; do
  if [[ -f "$HOME/$target" && "$(<"$HOME/$target")" == "$(jq -r --arg t "$target" '.homeText[$t]' <<< "$declared")" ]]; then
    check "~/$target holds its declared text"
  else
    fail "~/$target does not hold its declared text (task install writes it)"
  fi
done

# --- profile: the profile directory holds its own files only ------------------
info "profile ($PROFILE)"
typeset -r PROFILE_DIR="profiles/$PROFILE"
# profiles/.gitignore allows a profile directory exactly five files; anything else it ignores
# (a private key, say) is a cross. Finder's .DS_Store is not.
stray=$(git -C "$CHECKOUT" ls-files --others --ignored --exclude-standard -- profiles | grep -v '/\.DS_Store$' || true)
if [[ -z "$stray" ]]; then
  check "profiles/: no file beyond the five a profile holds"
else
  for f in ${(f)stray}; do fail "$f: not a profile file (profiles/.gitignore); a private key never belongs here"; done
fi

# --- packages: brew bundle check, then every cask's app artifact ------------
info "packages"
brewfile=$(mktemp)
trap 'rm -f "$brewfile" $hotkeys' EXIT
j .brewfile > "$brewfile"
if brew bundle check --no-upgrade --file="$brewfile" >/dev/null 2>&1; then
  check "brew bundle check: every declared formula, cask, mas app and extension is installed"
else
  fail "brew bundle check:"
  # the detail exits 1 as well; the cross is recorded, so keep reading the other domains
  brew bundle check --no-upgrade --verbose --file="$brewfile" 2>&1 | sed 's/^/      /' || true
fi
installed=$(brew info --installed --json=v2 2>/dev/null || echo '{}')
# homebrew.casks is a list of records (name, args, greedy ...), so take the name
for cask in ${(f)"$(j '.casks[].name')"}; do
  token="${cask##*/}"
  record=$(jq -c --arg t "$token" '.casks[]? | select(.token == $t)' <<< "$installed")
  if [[ -z "$record" ]]; then
    fail "cask $token: declared but not in brew info --installed"
    continue
  fi
  apps=(${(f)"$(jq -r '[.artifacts[]? | .app[]? | strings] | .[]' <<< "$record")"})
  if (( ${#apps} == 0 )); then
    check "cask $token installed (no app artifact to probe)"
  fi
  for app in $apps; do
    if [[ -e "/Applications/$app" ]]; then check "cask $token: /Applications/$app"; else fail "cask $token: /Applications/$app missing"; fi
  done
done

# --- macOS defaults ----------------------------------------------------------
info "system"
# nix-darwin option group -> the domain nix-darwin writes it to
# (nix-darwin modules/system/defaults-write.nix). A group with values and no
# row here is a cross, so a newly used group forces a row.
typeset -A DOMAIN=(
  NSGlobalDomain  -g
  dock            com.apple.dock
  finder          com.apple.finder
  screencapture   com.apple.screencapture
  WindowManager   com.apple.WindowManager
  loginwindow     /Library/Preferences/com.apple.loginwindow
  trackpad        com.apple.AppleMultitouchTrackpad
  controlcenter   com.apple.controlcenter
  menuExtraClock  com.apple.menuextra.clock
  screensaver     com.apple.screensaver
  SoftwareUpdate  /Library/Preferences/com.apple.SoftwareUpdate
)

# compare DOMAIN KEY EXPECTED TYPE [SCOPE]: one defaults read, bools read back
# as 1/0, numbers compared numerically
compare() {
  local domain="$1" key="$2" expected="$3" type="$4" scope="${5:-}"
  local current label="${domain}.${key}${scope:+ (${scope#-})}"
  current=$(defaults ${scope:+$scope} read "$domain" "$key" 2>/dev/null || echo "<unset>")
  case "$type" in
    boolean) [[ "$expected" == true ]] && expected=1 || expected=0 ;;
  esac
  if [[ "$current" == "$expected" ]] ||
     { [[ "$type" == number && "$current" != "<unset>" ]] && (( current == expected )); }; then
    check "$label = $expected"
  else
    fail "$label: expected '$expected', got '$current'"
  fi
}

# a group nix eval could not serialise (tryEval failed): fine for a removed
# group nothing here uses, a cross for one the DOMAIN table expects values from
for group in ${(f)"$(j '.defaults | to_entries[] | select(.value == "<error>") | .key')"}; do
  [[ -n "$group" && -n "${DOMAIN[$group]:-}" ]] || continue
  fail "$group: failed to evaluate (removed or broken nix-darwin group)"
done

while IFS=$'\t' read -r group key value type; do
  [[ -n "$group" ]] || continue
  if [[ -z "${DOMAIN[$group]:-}" ]]; then
    fail "$group.$key: no domain mapping for nix-darwin group '$group' (add it to DOMAIN)"
    continue
  fi
  compare "${DOMAIN[$group]}" "$key" "$value" "$type"
done < <(j '
  .defaults | to_entries[]
  | select(.key != "CustomUserPreferences" and .key != "CustomSystemPreferences" and (.value | type) == "object")
  | .key as $g | .value | to_entries[]
  | select(.value != null and (.value | type) != "object" and (.value | type) != "array")
  | [$g, .key, (.value | tostring), (.value | type)] | @tsv')

# CustomSystemPreferences domains are full /Library/Preferences paths (system/README.md)
while IFS=$'\t' read -r domain key value type; do
  [[ -n "$domain" ]] || continue
  [[ "$domain" == NSGlobalDomain ]] && domain=-g
  compare "$domain" "$key" "$value" "$type"
done < <(j '
  (.defaults.CustomUserPreferences // {}), (.defaults.CustomSystemPreferences // {}) | to_entries[]
  | .key as $d | .value | to_entries[]
  | select(.value != null and (.value | type) != "object" and (.value | type) != "array")
  | [$d, .key, (.value | tostring), (.value | type)] | @tsv')

# a dictionary or list value (Firefox's policy) is written whole and compares whole, as JSON: jq's
# == ignores key order and 1000.0 against 1000; join, unlike @tsv, keeps the JSON's backslashes.
# ponytail: plutil -extract reads a dot in the key as a path, so a dotted key crosses; PlistBuddy
# -x -c 'Print :<key>' piped to plutil -convert json would read it
while IFS=$'\t' read -r domain key want; do
  [[ -n "$domain" ]] || continue
  got=$(defaults export "$domain" - 2>/dev/null | plutil -extract "$key" json -o - - 2>/dev/null) || got=null
  if jq -en --argjson w "$want" --argjson g "$got" '$w == $g' >/dev/null; then
    check "$domain.$key matches the declaration"
  else
    fail "$domain.$key: differs from the declaration (defaults read $domain $key; task install writes it)"
  fi
done < <(j '
  (.defaults.CustomUserPreferences, .defaults.CustomSystemPreferences) | objects | to_entries[]
  | .key as $d | .value | to_entries[] | select(.value | iterables)
  | [$d, .key, (.value | tojson)] | join("\t")')

while IFS=$'\t' read -r domain key value type; do
  [[ -n "$domain" ]] || continue
  compare "$domain" "$key" "$value" "$type" -currentHost
done < <(j '
  (.currentHost // {}) | to_entries[]
  | .key as $d | .value | to_entries[] | select(.value != null)
  | [$d, .key, (.value | tostring), (.value | type)] | @tsv')

# --- every read-back an owner registers (dotfiles.validate), sourced from this repo. The list
# is read whole first, so a read-back that reads stdin cannot eat the loop's input ---
for name file in ${(f)"$(j '.dotfiles.validate | to_entries[] | .key, .value')"}; do
  info "$name"
  source "$ROOT/$file"
done

exit $failed
