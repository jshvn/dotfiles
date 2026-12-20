#!/bin/zsh

# =============================================================================
# apps/git/functions/tidy.zsh -- git tidy: delete local branches already merged
#
# Purpose:      `git tidy` deletes each local branch whose upstream is gone and
#               whose content is on a remote's default branch: the tip is in
#               that branch's history, or merging the local branch into one of
#               its commits changes nothing (a squash or a rebase landed it).
#               It skips a branch checked out in a worktree, and one holding
#               anything no default branch ever held. It decides from the
#               fetched history alone, whatever hosts the remote.
# Depends on:   git 2.38 or later (merge-tree --write-tree).
# Side effects: fetches every remote with --prune; deletes local branches; the
#               trial merges leave unreachable objects for git gc.
# =============================================================================

set -euo pipefail

git fetch --all --prune --quiet || print -u2 'tidy: fetch failed, using cached state'

# each remote's default branch, as origin/main
mains=(${(f)"$(git for-each-ref --format='%(symref:short)' 'refs/remotes/*/HEAD')"})
if (( ! $#mains )); then
  print -u2 'tidy: no remote has a default branch here; run: git remote set-head <remote> --auto'
  exit 1
fi

# landed <branch> <main>: sets REPLY to the commit of <main> that holds
# everything <branch> has, and fails when none does.
# ponytail: one merge-tree for each first-parent commit of <main> since the
# branch forked, so a branch thousands of commits behind is slow. The upgrade
# path is to test only the commits that touch the branch's paths.
landed() {
  local branch=$1 main=$2 base commit
  if git merge-base --is-ancestor "$branch" "$main"; then
    REPLY=$branch
    return
  fi
  base=$(git merge-base "$branch" "$main") || return 1
  for commit in $(git rev-list --first-parent --reverse "$base..$main"); do
    if [[ $(git merge-tree --write-tree "$commit" "$branch" 2>/dev/null) == "$(git rev-parse "$commit^{tree}")" ]]; then
      REPLY=$commit
      return
    fi
  done
  return 1
}

deleted=0
skipped=0
# zsh runs the last stage of a pipeline in this shell, so the counts outlive the loop
git for-each-ref --format='%(refname:short) %(upstream:track) %(worktreepath)' refs/heads |
  while read -r branch track worktree; do
    [[ $track == '[gone]' ]] || continue
    if [[ -n $worktree ]]; then
      printf '  skipped  %-34s checked out at %s\n' "$branch" "$worktree"
      skipped=$((skipped + 1))
      continue
    fi
    where=
    for main in $mains; do
      if landed "$branch" "$main"; then
        where=$(git log -1 --format='%h %s' "$REPLY")
        break
      fi
    done
    if [[ -z $where ]]; then
      printf '  skipped  %-34s not merged into %s\n' "$branch" "${(j:, :)mains}"
      skipped=$((skipped + 1))
      continue
    fi
    if git branch -D "$branch" >/dev/null; then
      printf '  deleted  %-34s %s\n' "$branch" "$where"
      deleted=$((deleted + 1))
    fi
  done
print "$deleted deleted, $skipped skipped"
