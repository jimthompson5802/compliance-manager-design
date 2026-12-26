#!/usr/bin/env bash
#
# stay-current.sh — keep the stacked PR branches current with upstream/main.
# Implements steps 8-10 of stacked-pr-instructions.md:
#
#   8.  git fetch upstream
#   9.  In the parent worktree:  git merge upstream/main
#                                git push origin 4017-compliance-manager
#   10. In the phase 2 worktree: git merge 4017-compliance-manager
#                                git push origin 4017-compliance-manager-phase2
#
# Merge only, never rebase, never force-push.
#
# Usage:
#   scripts/stay-current.sh [-n|--dry-run] [-h|--help]
#
# Run it from any worktree of the repository (or the repo itself).
# After it finishes, run `npm ci` in each worktree before tests or builds.

set -euo pipefail

PARENT_BRANCH="4017-compliance-manager"
PHASE2_BRANCH="4017-compliance-manager-phase2"
UPSTREAM_REMOTE="upstream"
ORIGIN_REMOTE="origin"

DRY_RUN=0

usage() {
  sed -n '2,19p' "$0" | sed 's/^# \{0,1\}//'
}

for arg in "$@"; do
  case "$arg" in
    -n|--dry-run) DRY_RUN=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown argument: $arg" >&2; usage >&2; exit 2 ;;
  esac
done

log()  { printf '\n==> %s\n' "$*"; }
die()  { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

# Print a command; run it unless --dry-run.
run() {
  printf '+ %s\n' "$*"
  if [[ $DRY_RUN -eq 0 ]]; then
    "$@"
  fi
}

# Path of the worktree that has the given branch checked out (empty if none).
worktree_for_branch() {
  local branch="$1"
  git worktree list --porcelain | awk -v ref="refs/heads/${branch}" '
    $1 == "worktree" { path = substr($0, 10) }
    $1 == "branch" && $2 == ref { print path; exit }
  '
}

require_clean() {
  local dir="$1"
  if [[ -n "$(git -C "$dir" status --porcelain)" ]]; then
    die "Uncommitted changes in $dir. Commit or stash them first."
  fi
}

# ---------------------------------------------------------------------------
# Preflight
# ---------------------------------------------------------------------------
git rev-parse --git-dir >/dev/null 2>&1 || die "Not inside a git repository."

PARENT_WT="$(worktree_for_branch "$PARENT_BRANCH")"
PHASE2_WT="$(worktree_for_branch "$PHASE2_BRANCH")"

[[ -n "$PARENT_WT" ]] || die "No worktree has '$PARENT_BRANCH' checked out (see: git worktree list)."
[[ -n "$PHASE2_WT" ]] || die "No worktree has '$PHASE2_BRANCH' checked out (see: git worktree list)."

echo "Parent worktree:  $PARENT_WT"
echo "Phase 2 worktree: $PHASE2_WT"
[[ $DRY_RUN -eq 1 ]] && echo "(dry run: state-changing commands are printed, not executed; fetch still runs)"

require_clean "$PARENT_WT"
require_clean "$PHASE2_WT"

# ---------------------------------------------------------------------------
# Step 8: fetch upstream (fetch is read-only for branches, so it runs in dry-run too)
# ---------------------------------------------------------------------------
log "Step 8: fetch $UPSTREAM_REMOTE"
git fetch "$UPSTREAM_REMOTE"
git fetch "$ORIGIN_REMOTE"

# Nothing to do if the parent already contains upstream/main and phase 2 already contains the parent.
parent_current=0
phase2_current=0
git merge-base --is-ancestor "$UPSTREAM_REMOTE/main" "$PARENT_BRANCH" && parent_current=1
git merge-base --is-ancestor "$PARENT_BRANCH" "$PHASE2_BRANCH" && phase2_current=1

if [[ $parent_current -eq 1 && $phase2_current -eq 1 ]]; then
  echo "Both branches are already current with $UPSTREAM_REMOTE/main. Nothing to do."
  exit 0
fi

# ---------------------------------------------------------------------------
# Step 9: merge upstream/main into the parent and push
# ---------------------------------------------------------------------------
log "Step 9: merge $UPSTREAM_REMOTE/main into $PARENT_BRANCH"
if [[ $parent_current -eq 1 ]]; then
  echo "$PARENT_BRANCH already contains $UPSTREAM_REMOTE/main; skipping merge."
else
  # If the parent's remote has commits we lack (e.g. the GitHub "Update branch"
  # button was used), a push would be rejected. Stop and let the user pull first.
  if ! git merge-base --is-ancestor "$ORIGIN_REMOTE/$PARENT_BRANCH" "$PARENT_BRANCH"; then
    die "$ORIGIN_REMOTE/$PARENT_BRANCH has commits not in local $PARENT_BRANCH. Run 'git pull' in $PARENT_WT first."
  fi
  run git -C "$PARENT_WT" merge --no-edit "$UPSTREAM_REMOTE/main"
fi
run git -C "$PARENT_WT" push "$ORIGIN_REMOTE" "$PARENT_BRANCH"

# ---------------------------------------------------------------------------
# Step 10: merge the parent into phase 2 and push
# (Never merge upstream/main straight into phase 2.)
# ---------------------------------------------------------------------------
log "Step 10: merge $PARENT_BRANCH into $PHASE2_BRANCH"
if [[ $DRY_RUN -eq 1 && $parent_current -eq 0 ]]; then
  echo "(dry run: the parent merge above was not performed, so phase 2 is shown as needing the merge)"
  phase2_current=0
elif git merge-base --is-ancestor "$PARENT_BRANCH" "$PHASE2_BRANCH"; then
  phase2_current=1
fi

if [[ $phase2_current -eq 1 ]]; then
  echo "$PHASE2_BRANCH already contains $PARENT_BRANCH; skipping merge."
else
  run git -C "$PHASE2_WT" merge --no-edit "$PARENT_BRANCH"
fi
run git -C "$PHASE2_WT" push "$ORIGIN_REMOTE" "$PHASE2_BRANCH"

# ---------------------------------------------------------------------------
log "Done."
echo "Next: run 'npm ci' in each worktree before tests or builds:"
echo "  (cd \"$PARENT_WT\" && npm ci)"
echo "  (cd \"$PHASE2_WT\" && npm ci)"
