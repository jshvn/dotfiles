# =============================================================================
# apps/claude-code/validate.zsh -- read back the jshvn/ai checkout
#
# Purpose:      Sourced by tasks/validate.zsh while the app is on (default.nix
#               registers it). The jshvn/ai checkout is at its declared ref (a
#               branch, a tag or a commit), and that repo's own task validate
#               passes.
# Depends on:   tasks/validate.zsh (j, check, fail, need); git; task.
# Side effects: none of its own; it runs the ai repo's task validate.
# =============================================================================

need '.dotfiles.apps."claude-code".dir' string || return 0
need '.dotfiles.apps."claude-code".ref' string || return 0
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
