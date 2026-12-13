# =============================================================================
# system/dock/validate.zsh -- read back the Dock's tile lists
#
# Purpose:      Sourced by tasks/validate.zsh while the concern is on
#               (default.nix registers it). Each tile list the declaration
#               holds (the arrays validate's defaults loop skips) matches the
#               Dock's, tile by tile and in order.
# Depends on:   tasks/validate.zsh (j, check, fail, $declared); defaults;
#               plutil; jq.
# Side effects: a temp export of the Dock's defaults, removed.
# =============================================================================

# The Dock keeps each tile as a percent-encoded file:// URL ending in /, so the lists compare as
# decoded paths, in order; a spacer has no URL on either side. A folder's tile also holds how it
# is sorted and shown, and those compare with its path. The Dock drops a tile whose app is
# missing when it restarts, as a cask app is on a Mac's first switch (default.nix).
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
