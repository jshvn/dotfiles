# =============================================================================
# system/display/validate.zsh -- read back the display preset and display sleep
#
# Purpose:      Sourced by tasks/validate.zsh while the concern is on
#               (default.nix registers it). The built-in panel is at the More
#               Space preset, and display sleep is the declared minutes on
#               every power source.
# Depends on:   tasks/validate.zsh (j, check, fail, warn, need, $ROOT); swift
#               (Xcode CLT); pmset; system/display/display-mode.swift.
# Side effects: none.
# =============================================================================

need .displaySleep number || return 0
# display-mode.swift verify exits 0 at More Space, 1 in another mode, 2 with no active built-in
# panel or no HiDPI mode (lid closed on a dock, a mirrored display), 64 on usage. Exit 2 leaves
# nothing to read back, which is not drift.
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
