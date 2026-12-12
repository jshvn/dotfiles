#!/bin/zsh

# =============================================================================
# tasks/validate.zsh -- read the whole declared state back from the live system
#
# Purpose:      Nix activates state but never reads it back. This takes the
#               evaluated declaration (JSON on stdin, tasks/shape.nix through
#               `task validate`) and verifies, domain by domain, that
#               the machine matches it: shell plumbing and every /etc file
#               the switch links, the Mac's names and DNS servers, every link
#               and generated home file and that aliases.d and env.d hold
#               nothing else,
#               the profile identity (git email, ssh agent), the Mac's agent
#               keys and that an agent's git and ssh use them, every Homebrew
#               package and cask artifact, the jshvn/ai checkout, the Lumo
#               Code binary and its signature, and every
#               macOS default plus the Dock's tiles, the display preset and sleep, the
#               symbolic hotkeys, the application firewall, Terminal's
#               profile, Rex's custom themes and Firefox's policy, warning for each policy
#               preference Firefox Sync now carries, the NextDNS proxy, and
#               two settings made by hand (docs/MACHINES.md): the screen
#               lock and the default browser. Last, it sources every
#               read-back an owner registers (dotfiles.validate), each under
#               its name. A path it reads that the declaration lacks is a
#               cross before anything is read back.
#               One check/cross line per item; exits 1 on any drift.
# Depends on:   jq; git; brew; defaults; dscl; PlistBuddy; plutil; scutil; ssh-add;
#               ssh-keygen; networksetup; sysadminctl;
#               pmset; socketfilterfw; swift (Xcode CLT); unzip; launchctl; curl;
#               codesign;
#               tasks/messages.zsh; the read-backs dotfiles.validate registers;
#               system/display/display-mode.swift;
#               apps/terminal/clear-dark.terminal; apps/rex/custom-themes.json;
#               DOTFILES_STATE env var (the Taskfile's STATE); MACHINE env var
#               (the selected machine name, optional).
# Side effects: none (read-only; temp files for the Brewfile, the hotkeys, the
#               Dock, Terminal and Rex).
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

# The contract with tasks/shape.nix: every path read below, and its type. One that is missing
# or of another type is a cross here, so an option renamed in the declaration never turns a
# read-back into a loop over nothing or a block that does not run. A registered read-back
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
  need(.defaults.CustomSystemPreferences; "object"), need(.currentHost; "object"),
  need(.dotfiles.system.display; "boolean"), need(.dotfiles.system.input; "boolean"),
  need(.dotfiles.system.security; "boolean"),
  need(.dotfiles.apps."claude-code".enable; "boolean"),
  need(.dotfiles.apps."lumo-code".enable; "boolean"),
  need(.dotfiles.apps.firefox.enable; "boolean"), need(.dotfiles.apps.nextdns.enable; "boolean"),
  need(.dotfiles.apps.raycast.enable; "boolean"),
  need(.dotfiles.apps.raycast.freeCmdSpace; "boolean"),
  need(.dotfiles.apps.rex.enable; "boolean"), need(.dotfiles.apps.terminal.enable; "boolean"),
  (select(.dotfiles.system.display == true) | need(.displaySleep; "number")),
  (select(.dotfiles.apps."claude-code".enable == true)
    | need(.dotfiles.apps."claude-code".dir; "string"),
      need(.dotfiles.apps."claude-code".ref; "string")),
  (select(.dotfiles.apps.firefox.enable == true)
    | need(.defaults.CustomUserPreferences."org.mozilla.firefox".Preferences; "object"))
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

# --- profile identity: stray files, git email, the 1Password agent ------------
info "profile ($PROFILE)"
typeset -r PROFILE_DIR="profiles/$PROFILE"
# where git reads its own config, and where the switch links the overlay and the signing program
typeset -r GIT_CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/git"
# profiles/.gitignore allows a profile directory exactly five files; anything else it ignores
# (a private key, say) is a cross. Finder's .DS_Store is not.
stray=$(git -C "$CHECKOUT" ls-files --others --ignored --exclude-standard -- profiles | grep -v '/\.DS_Store$' || true)
if [[ -z "$stray" ]]; then
  check "profiles/: no file beyond the five a profile holds"
else
  for f in ${(f)stray}; do fail "$f: not a profile file (profiles/.gitignore); a private key never belongs here"; done
fi
expected_email=$(git config -f "$CHECKOUT/$PROFILE_DIR/git" user.email 2>/dev/null || true)
if [[ -z "$expected_email" ]]; then
  warn "$PROFILE_DIR/git sets no user.email, git email check skipped"
else
  actual_email=$(git -C "$CHECKOUT" config user.email 2>/dev/null || true)
  if [[ "$actual_email" == "$expected_email" ]]; then
    check "git user.email = $expected_email (this checkout, through $GIT_CONFIG_DIR/profile)"
  else
    fail "git user.email in this checkout: expected '$expected_email', got '$actual_email'"
  fi
fi
if [[ "${SSH_AUTH_SOCK:-}" == *2BUA8C4S2C.com.1password* ]]; then
  check "SSH_AUTH_SOCK is the 1Password agent (env.d)"
else
  fail "SSH_AUTH_SOCK is '${SSH_AUTH_SOCK:-}', expected the 1Password agent socket (env.d/1password.zsh)"
fi
pub="$CHECKOUT/$PROFILE_DIR/key.pub"
body=$(awk '$1 ~ /^(ssh-|ecdsa-|sk-)/ {print $2; exit}' "$pub" 2>/dev/null || true)
if [[ -z "$body" ]]; then
  warn "no real public key at $PROFILE_DIR/key.pub, ssh-add check skipped"
elif ssh-add -L 2>/dev/null | awk '$1 ~ /^(ssh-|ecdsa-|sk-)/ {print $2}' | grep -qF "$body"; then
  check "ssh-add -L offers $PROFILE_DIR/key.pub"
else
  fail "ssh-add -L does not offer $PROFILE_DIR/key.pub"
fi
# The Mac's agent keys, on a Mac with a record (machines/<name>.pub; docs/MACHINES.md makes the
# keys). They are read back the way an agent meets them: through git's signing program and the
# ssh config, with AI_AGENT set, which is all that makes a process an agent.
agent_host=$(j .names.LocalHostName)
agent_signing="$HOME/.ssh/id_ecdsa_sk_rk_agent-signing"
agent_login="$HOME/.ssh/id_ecdsa_sk_rk_agent-login"
if [[ ! -f "$CHECKOUT/machines/$agent_host.pub" ]]; then
  warn "no machines/$agent_host.pub: this Mac's agent keys are not recorded, agent key checks skipped"
else
  # signing: the repo's script, as an agent, signs in place of the key git names, and the
  # signature is one allowed_signers trusts as this Mac's
  agent_msg=$(mktemp)
  print -r -- dotfiles-validate > "$agent_msg"
  if [[ ! -f "$agent_signing" ]]; then
    fail "agent signing key: no handle at $agent_signing; export it, or make the key (docs/MACHINES.md)"
  elif ! AI_AGENT=validate zsh "$CHECKOUT/apps/git/sign.zsh" -Y sign -n git \
      -f "$CHECKOUT/$PROFILE_DIR/key.pub" "$agent_msg" >/dev/null 2>&1; then
    fail "agent signing key: git's signing program cannot sign as an agent with $agent_signing; export the handle again, or make the key again if the Secure Enclave has lost it (docs/MACHINES.md)"
  elif ssh-keygen -q -Y verify -n git -I "agent@$agent_host" -f "$GIT_CONFIG_DIR/allowed_signers" \
      -s "$agent_msg.sig" < "$agent_msg" >/dev/null 2>&1; then
    check "agent signing key: an agent's commit is signed as agent@$agent_host (machines/$agent_host.pub)"
  else
    fail "agent signing key: allowed_signers does not trust this Mac's key as agent@$agent_host; run task install, or record $agent_signing.pub in machines/$agent_host.pub"
  fi
  rm -f "$agent_msg" "$agent_msg.sig"
  if [[ "$(git config --global --get --path gpg.ssh.program 2>/dev/null || true)" == "$GIT_CONFIG_DIR/sign.zsh" ]]; then
    check "git signs through $GIT_CONFIG_DIR/sign.zsh"
  else
    fail "git's gpg.ssh.program is not $GIT_CONFIG_DIR/sign.zsh, so an agent's commit would not use the agent key"
  fi
  # login: the key signs, and ssh picks it for an agent and the 1Password agent for Josh. Which
  # hosts trust it is jgrid.net's and GitHub's to say.
  if [[ ! -f "$agent_login" ]]; then
    fail "agent login key: no handle at $agent_login; export it, or make the key (docs/MACHINES.md)"
  elif print -r -- dotfiles-validate | SSH_AUTH_SOCK= SSH_SK_PROVIDER=/usr/lib/ssh-keychain.dylib \
      ssh-keygen -q -Y sign -n git -f "$agent_login.pub" >/dev/null 2>&1; then
    check "agent login key: this Mac can sign with it"
  else
    fail "agent login key: this Mac cannot sign with $agent_login; export the handle again, or make the key again if the Secure Enclave has lost it (docs/MACHINES.md)"
  fi
  agent_ssh=$(AI_AGENT=validate ssh -G -T github.com 2>/dev/null || true)
  if grep -q '^identityfile .*id_ecdsa_sk_rk_agent-login$' <<< "$agent_ssh" \
      && grep -qx 'identityagent none' <<< "$agent_ssh" \
      && ! env -u AI_AGENT ssh -G -T github.com 2>/dev/null | grep -q 'id_ecdsa_sk_rk_agent-login$'; then
    check "ssh offers github.com the agent login key for an agent, and not for Josh"
  else
    fail "ssh does not pick the agent login key for an agent only (apps/ssh/config tags the connection, the profile's ssh file names the hosts)"
  fi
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

# --- claude-code: the jshvn/ai checkout at its ref ---------------------------
if [[ "$(j '.dotfiles.apps."claude-code".enable')" == true ]]; then
  info "claude-code"
  dir=$(j '.dotfiles.apps."claude-code".dir')
  ref=$(j '.dotfiles.apps."claude-code".ref')
  if ! git -C "$dir" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    fail "no checkout at $dir"
  else
    head=$(git -C "$dir" rev-parse HEAD)
    branch=$(git -C "$dir" symbolic-ref -q --short HEAD 2>/dev/null || true)
    tag=$(git -C "$dir" rev-parse -q --verify "refs/tags/$ref^{commit}" 2>/dev/null || true)
    if [[ "$branch" == "$ref" || "$tag" == "$head" || "$head" == "$ref"* ]]; then
      check "$dir at $ref"
    else
      fail "$dir is at ${branch:-${head:0:12}}, declared $ref"
    fi
    if [[ -f "$dir/Taskfile.yml" ]]; then
      if task -d "$dir" validate >/dev/null 2>&1; then check "ai repo: task validate passed"; else fail "ai repo: task validate failed (run: task -d $dir validate)"; fi
    fi
  fi
fi

# --- lumo-code: the binary from Proton's installer, signed by Proton AG -------
if [[ "$(j '.dotfiles.apps."lumo-code".enable')" == true ]]; then
  info "lumo-code"
  lumo="$HOME/.local/bin/lumo"
  if [[ ! -x "$lumo" ]]; then
    fail "$lumo missing (run Proton's installer: https://developer.proton.me/lumo-code/guides/get-started)"
  elif codesign --verify --strict -R='anchor apple generic and certificate leaf[subject.OU] = "2SB5Z68H26"' "$lumo" 2>/dev/null; then
    check "$lumo is signed by Proton AG"
  else
    fail "$lumo is not signed by Proton AG's Developer ID (2SB5Z68H26)"
  fi
fi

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

# The Dock's tile lists (the arrays the loop above skips). The Dock keeps each tile as a
# percent-encoded file:// URL ending in /, so the lists compare as decoded paths, in order; a
# spacer has no URL on either side. A folder's tile also holds how it is sorted and shown, and
# those compare with its path. The Dock drops a tile whose app is missing when it restarts,
# as a cask app is on a Mac's first switch (system/dock/).
dock=$(mktemp)
defaults export com.apple.dock "$dock" 2>/dev/null || true
tile_path() { local u=${${1#file://}%/}; printf '%b' "${u//\%/\\x}"; }
for key in ${(f)"$(j '.defaults.dock | objects | to_entries[] | select(.value | type == "array") | .key')"}; do
  want=() got=()
  # the unit separator, not a tab: read drops an empty field between whitespace separators
  while IFS=$'\x1f' read -r u look; do
    want+=("$(tile_path "$u")$look")
  done < <(jq -r --arg key "$key" '.defaults.dock[$key][] | ."tile-data"
    | [(."file-data"._CFURLString // "spacer"),
       ([("arrangement", "displayas", "showas") as $a | select(.[$a] != null) | " \($a)=\(.[$a])"] | join(""))]
    | join("\u001f")' <<< "$declared")
  for (( i = 0; i < $(plutil -extract "$key" raw -o - "$dock" 2>/dev/null || echo 0); i++ )); do
    u=$(plutil -extract "$key.$i.tile-data.file-data._CFURLString" raw -o - "$dock" 2>/dev/null || echo spacer)
    look=""
    for a in arrangement displayas showas; do
      if v=$(plutil -extract "$key.$i.tile-data.$a" raw -o - "$dock" 2>/dev/null); then look+=" $a=$v"; fi
    done
    got+=("$(tile_path "$u")$look")
  done
  missing=(${want:|got})
  if [[ "${(pj:\n:)want}" == "${(pj:\n:)got}" ]]; then
    check "dock.$key = ${#want} tiles"
  else
    fail "dock.$key: expected ${#want} tiles in order, got ${#got}; missing: ${(j:, :)missing:-none}"
  fi
done
rm -f "$dock"

# display-mode.swift verify exits 0 at More Space, 1 in another mode, 2 with no active built-in
# panel or no HiDPI mode (lid closed on a dock, a mirrored display), 64 on usage. Exit 2 leaves
# nothing to read back, which is not drift.
if [[ "$(j .dotfiles.system.display)" == true ]]; then
  rc=0
  out=$(swift "$ROOT/system/display/display-mode.swift" verify 2>&1) || rc=$?
  case $rc in
    0) check "display.builtin = More Space ($out)" ;;
    2) warn "display.builtin: not checked, no active built-in panel ($out)" ;;
    *) fail "display.builtin: $out" ;;
  esac
  # pmset -g custom needs no sudo: one displaysleep line per power source (AC, battery).
  # distinct is (u) of the array itself: inside double quotes zsh joins the array first
  sleeps=(${(f)"$(pmset -g custom | awk '$1 == "displaysleep" { print $2 }')"})
  distinct=(${(u)sleeps})
  if (( ${#distinct} == 1 )) && [[ "$distinct[1]" == "$(j .displaySleep)" ]]; then
    check "display.sleep = $(j .displaySleep) min on every power source"
  else
    fail "display.sleep: expected $(j .displaySleep) on every power source, got ${sleeps:-<unset>}"
  fi
fi

# --getglobalstate needs no sudo: "Firewall is enabled. (State = 1)", or State = 2 for on and
# block-all, both enabled; State = 0 is off
if [[ "$(j .dotfiles.system.security)" == true ]]; then
  fw=$(/usr/libexec/ApplicationFirewall/socketfilterfw --getglobalstate 2>&1 || true)
  if [[ "$fw" == *'(State = '[12]')'* ]]; then
    check "security.firewall = enabled"
  else
    fail "security.firewall: expected enabled, got '${fw:-<unset>}'"
  fi
  # set by hand, once per Mac (docs/MACHINES.md): sysadminctl wants the account password on a
  # tty to change it, and nothing to report it
  lock=$(sysadminctl -screenLock status 2>&1 || true)
  if [[ "$lock" == *'screenLock delay is immediate'* ]]; then
    check "security.screenLock = immediate"
  else
    fail "security.screenLock: expected immediate, got '${lock##*\] }' (sysadminctl -screenLock immediate -password -)"
  fi
fi

if [[ "$(j '.dotfiles.apps.raycast.enable and .dotfiles.apps.raycast.freeCmdSpace')" == true ]]; then
  hotkey_off 64 "spotlight.cmd-space (freed for Raycast)"
fi
if [[ "$(j .dotfiles.system.input)" == true ]]; then
  hotkey_off 60 "input.ctrl-space (previous input source)"
  hotkey_off 61 "input.ctrl-opt-space (next input source)"
  hotkey_off 65 "finder.cmd-opt-space (search window)"
fi

# Terminal's Clear Dark profile (apps/terminal/), written with -dict-add, compared whole: a font or
# colour changed in Terminal since the switch shows here until it is copied back
if [[ "$(j .dotfiles.apps.terminal.enable)" == true ]]; then
  terminal=$(mktemp)
  defaults export com.apple.Terminal "$terminal" 2>/dev/null || true
  if cmp -s <(plutil -convert xml1 -o - "$ROOT/apps/terminal/clear-dark.terminal") \
            <(plutil -extract 'Window Settings.Clear Dark' xml1 -o - "$terminal" 2>/dev/null); then
    check "Terminal profile Clear Dark = apps/terminal/clear-dark.terminal"
  else
    fail "Terminal profile Clear Dark differs from apps/terminal/clear-dark.terminal (switch, then quit and reopen Terminal; or copy it back, apps/terminal/default.nix)"
  fi
  rm -f "$terminal"
fi

# Rex's custom themes (apps/rex/), one JSON list in a data key, compared as JSON. PlistBuddy, not
# plutil: its key paths split on colons, so the dots in Rex's key names are safe
if [[ "$(j .dotfiles.apps.rex.enable)" == true ]]; then
  rex=$(mktemp)
  defaults export com.superlogical.rex "$rex" 2>/dev/null || true
  if /usr/libexec/PlistBuddy -c 'Print :Workspace.customThemes' "$rex" 2>/dev/null |
       jq -e --slurpfile want "$ROOT/apps/rex/custom-themes.json" '. == $want[0]' >/dev/null 2>&1; then
    check "Rex custom themes = apps/rex/custom-themes.json"
  else
    fail "Rex custom themes differ from apps/rex/custom-themes.json (quit Rex, switch, reopen it; or copy them back, apps/rex/default.nix)"
  fi
  rm -f "$rex"
fi

# Firefox's policy holds only what Firefox Sync does not carry (apps/firefox/): a preference that
# joins Sync's list, a services.sync.prefs.sync.<pref> default in the installed app, is a warning
# to remove it. unzip exits 2 on omni.ja's layout but extracts the files, so only its output counts
if [[ "$(j .dotfiles.apps.firefox.enable)" == true ]]; then
  info "firefox"
  ff=/Applications/Firefox.app/Contents/Resources
  synced=(${${(f)"$({ unzip -p "$ff/browser/omni.ja" 'defaults/preferences/*.js'; unzip -p "$ff/omni.ja" greprefs.js; } \
    2>/dev/null | grep -o 'services\.sync\.prefs\.sync\.[^"]*' || true)"}#services.sync.prefs.sync.})
  managed=(${(f)"$(j '.defaults.CustomUserPreferences."org.mozilla.firefox".Preferences | keys[]')"})
  now=(${managed:*synced})
  if (( ! ${#synced} )); then
    warn "firefox: could not read Firefox Sync's preference list from /Applications/Firefox.app"
  elif (( ${#now} )); then
    for pref in $now; do
      warn "firefox: Firefox Sync now carries $pref; remove it from apps/firefox/default.nix"
    done
  else
    check "firefox: Sync carries none of the ${#managed} policy preferences (it carries ${#synced})"
  fi
  # set by hand, once per Mac (docs/MACHINES.md).
  # ponytail: read from defaults' text form of the handler list, where a dictionary's keys
  # print in order, so each handler's line comes before its scheme's. A scheme without a
  # handler of its own would take the one before it; plutil cannot convert the list (it holds
  # dates), so the upgrade is an NSWorkspace call from Swift.
  browser=$(defaults read com.apple.LaunchServices/com.apple.launchservices.secure LSHandlers 2>/dev/null |
    awk '/LSHandlerRoleAll/ { role = $3 } /LSHandlerURLScheme = https;/ { print role; exit }' | tr -d '";' || true)
  if [[ "$browser" == org.mozilla.firefox ]]; then
    check "firefox: the default web browser"
  else
    fail "firefox: the default web browser is '${browser:-<unset>}' (System Settings > Desktop & Dock > Default web browser)"
  fi
fi

# NextDNS (apps/nextdns/): the daemon runs, its program is in the Nix store (the daemon is root,
# and root runs nothing Josh's account can write), and test.nextdns.io sees this Mac's queries come
# through it. The test answers for the path curl's own lookup took: Proton's custom DNS with the
# VPN on, the network service's DNS (or a configuration profile that overrides it) with it off.
# Its profile field is a fingerprint, not the ID, so the device name stands in for it.
if [[ "$(j .dotfiles.apps.nextdns.enable)" == true ]]; then
  info "nextdns"
  if launchctl print system/org.nixos.nextdns 2>/dev/null | grep -q 'state = running'; then
    check "nextdns: daemon org.nixos.nextdns running"
  else
    fail "nextdns: daemon org.nixos.nextdns not running (task install)"
  fi
  if launchctl print system/org.nixos.nextdns 2>/dev/null | grep -q 'program = /nix/store/'; then
    check "nextdns: the daemon's program is in the Nix store"
  else
    fail "nextdns: the daemon's program is not in the Nix store, so a process running as Josh can replace what root runs (task install)"
  fi
  host=$(j .names.LocalHostName)
  seen=$(curl -fsSL --max-time 5 https://test.nextdns.io 2>/dev/null \
    | jq -r '"\(.status) \(.clientName) \(.deviceName)"' 2>/dev/null || true)
  if [[ -z "$seen" ]]; then
    warn "nextdns: could not reach test.nextdns.io"
  elif [[ "$seen" == "ok nextdns-cli $host" ]]; then
    check "nextdns: test.nextdns.io sees $host through the proxy"
  else
    fail "nextdns: test.nextdns.io reports '$seen', not 'ok nextdns-cli $host' (within a minute of a network change the backup can answer: run again; VPN on: Proton's custom DNS must be 127.0.0.1; VPN off: remove every DNS configuration profile; docs/MACHINES.md)"
  fi
fi

# --- every read-back an owner registers (dotfiles.validate), sourced from this repo. The list
# is read whole first, so a read-back that reads stdin cannot eat the loop's input ---
for name file in ${(f)"$(j '.dotfiles.validate | to_entries[] | .key, .value')"}; do
  info "$name"
  source "$ROOT/$file"
done

exit $failed
