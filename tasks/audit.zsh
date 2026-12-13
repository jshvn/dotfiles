#!/bin/zsh

# =============================================================================
# tasks/audit.zsh -- drift the declaration cannot see: extra state and known CVEs
#
# Purpose:      validate asks "is everything declared present?"; this asks the
#               other direction: what is on the machine beyond the declaration
#               (packages brew would clean up, taps and trust grants nobody
#               declared, symlinks into the checkout nothing registered) and
#               which installed formulae carry known vulnerabilities. Takes the
#               evaluated declaration on stdin (`task audit`). Findings are
#               warnings and never change the exit code.
# Depends on:   DOTFILES_STATE env var (the Taskfile's STATE); jq; brew
#               (`brew vulns` queries OSV.dev); tasks/messages.zsh;
#               tasks/audit-brew-cleanup.zsh; tasks/audit-trust.zsh;
#               tasks/audit-links.zsh.
# Side effects: none (read-only; temp files for the Brewfile and scan inputs).
# =============================================================================

set -euo pipefail

typeset -r HERE="${0:A:h}"
source "$HERE/messages.zsh"
# read-only: brew must not update itself mid-audit (its update report would land in the output)
export HOMEBREW_NO_AUTO_UPDATE=1

declared=$(cat)
if ! jq -e '.dotfiles | type == "object"' <<< "$declared" >/dev/null 2>&1; then
  cross "no declaration on stdin (expected the JSON task audit produces with nix eval)"
  exit 1
fi
j() { jq -r "$1" <<< "$declared"; }
typeset -r CHECKOUT="$(j .dotfiles.checkout)"
: "${DOTFILES_STATE:?DOTFILES_STATE must be set (run via task audit)}"
drift=0

tmpdir=$(mktemp -d)
trap 'rm -rf "$tmpdir"' EXIT
j .brewfile > "$tmpdir/Brewfile"

# --- packages installed beyond the declaration -------------------------------
info "packages beyond the declaration (brew bundle cleanup, dry run)"
# stdin from /dev/null: without a terminal brew lists and never prompts; it exits 1 when it would
# uninstall something, so a non-zero exit with nothing listed means the dry run itself failed
rc=0
brew bundle cleanup --file="$tmpdir/Brewfile" < /dev/null > "$tmpdir/cleanup" 2>/dev/null || rc=$?
extra=$(zsh "$HERE/audit-brew-cleanup.zsh" < "$tmpdir/cleanup")
if [[ -n "$extra" ]]; then
  while IFS=$'\t' read -r kind name; do
    warn "drift: $kind: $name"
    drift=$((drift + 1))
  done <<< "$extra"
elif (( rc != 0 )); then
  cross "brew bundle cleanup dry run failed (exit $rc): what cleanup would remove is unknown"
  drift=$((drift + 1))
else
  check "nothing installed beyond the declaration"
fi

# --- taps and trust grants nobody declared -----------------------------------
info "taps and trust"
j '.taps[].name' | sort -u > "$tmpdir/declared" # homebrew.taps is a list of records
brew tap 2>/dev/null | sort -u > "$tmpdir/installed" || true
brew trust --json v1 2>/dev/null > "$tmpdir/trust" || true
findings=$(zsh "$HERE/audit-trust.zsh" "$tmpdir/declared" "$tmpdir/installed" "$tmpdir/trust")
if [[ -z "$findings" ]]; then
  check "every tap and trust grant is declared"
else
  while IFS= read -r line; do
    warn "drift: $line"
    drift=$((drift + 1))
  done <<< "$findings"
  info "task prune untaps an undeclared tap and resets the grants; a grant alone: brew untrust <name>"
fi

# --- symlinks into the checkout that nothing registers -----------------------
info "orphan links"
# the scan roots: XDG_CONFIG_HOME (ZDOTDIR lies under it), the state directory, and each other
# home directory a registered link's first component names
tops=(${(f)"$(j '[.dotfiles.links | keys[] | split("/")[0] | select(. != ".config" and . != ".local")] | unique[]')"})
orphans=$(j '.dotfiles.links | keys[]' | sed "s|^|$HOME/|" | zsh "$HERE/audit-links.zsh" "$CHECKOUT" \
  "${XDG_CONFIG_HOME:-$HOME/.config}" "$DOTFILES_STATE" "$HOME/"${^tops})
if [[ -z "$orphans" ]]; then
  check "no orphan links into the checkout"
else
  while IFS= read -r line; do
    warn "orphan: $line"
    drift=$((drift + 1))
  done <<< "$orphans"
fi

# --- known vulnerabilities in every installed formula -------------------------
# every installed formula, not --brewfile: about half of them are dependencies the Brewfile
# does not list
info "brew vulns (severity >= high)"
vulns=$(brew vulns --severity=high --json 2>/dev/null || true)
# the shape the lines below read: anything else is a failed scan, never a clean one
if ! jq -e '
  (.checked | type == "number") and (.skipped_formulae | type == "array")
  and (.unscanned_formulae | type == "object") and (.outdated_without_sbom | type == "array")
  and (.findings | type == "array")
  and all(.findings[]; (.formula | type == "string") and (.vulnerabilities | type == "array"))
' <<< "$vulns" >/dev/null 2>&1; then
  cross "brew vulns returned no JSON in the shape audit reads (offline, OSV.dev unreachable, or brew changed it)"
  exit 1
fi
found=$(jq -r '.findings[] | .formula as $f | .vulnerabilities[] | "\($f): \(.id) (\(.severity))"' <<< "$vulns")
if [[ -z "$found" ]]; then
  check "no findings in $(jq .checked <<< "$vulns") formulae"
else
  while IFS= read -r line; do
    warn "vuln: $line"
    drift=$((drift + 1))
  done <<< "$found"
fi
# what the scan could not cover: no source it can match (skipped), an untrusted tap or a formula
# that would not load (unscanned), an outdated formula with no SBOM. Reported, never counted.
unseen=$(jq -r '[.skipped_formulae[], (.unscanned_formulae | keys[]), .outdated_without_sbom[]] | unique
  | if length > 0 then "\(length) not scanned: \(join(" "))" else empty end' <<< "$vulns")
[[ -z "$unseen" ]] || info "$unseen"

if (( drift == 0 )); then
  success "audit: clean"
else
  warn "audit: $drift finding(s)"
fi
