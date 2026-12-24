# Stacked PR: phase 2 on top of #4141

Situation:

- #4141 (draft, `finos/architecture-as-code`): head is `4017-compliance-manager` on the fork (`origin`).
- Phase 2 branch: `4017-compliance-manager-phase2`, based on `4017-compliance-manager`.
- Goal: phase 2 is visible to maintainers as a draft PR. Reviewers see as few commits as possible. Both branches stay current with `upstream/main`.
- Both PRs are squash-merged. Squash is the only merge method.

Limit: #4141's head branch is on the fork, so it cannot be the base of a PR in `finos/architecture-as-code`. The phase 2 PR targets `main`. Its Commits tab also lists #4141's commits. Give reviewers the phase 2-only compare link (step 7).

Worktrees: `wt/4017-compliance-manager` (parent) and `wt/4017-compliance-manager-phase2`. Branches and tags are shared by all worktrees. Each worktree has its own `node_modules`.

## Part 1: Check the starting state

1. `git fetch upstream && git fetch origin`
   - Updates the local copy of both remotes.
2. `gh pr view 4141 --repo finos/architecture-as-code --json headRefName,headRefOid,isCrossRepository,isDraft`
   - Confirms the head is `4017-compliance-manager` on the fork. `headRefOid` should match `git rev-parse origin/4017-compliance-manager`.
3. `git merge-base --is-ancestor origin/4017-compliance-manager 4017-compliance-manager-phase2 && echo "phase2 contains parent"`
   - Confirms phase 2 is built on the parent's current tip.
4. `git log --oneline upstream/main..4017-compliance-manager-phase2`
   - Lists #4141's commits, then phase 2's commits. This is what the phase 2 PR's Commits tab shows.

If `upstream/main` has commits that the branches lack, do Part 3 before Part 2.

## Part 2: Create the phase 2 draft PR

5. Run `npm ci` in the phase 2 worktree, then the pre-push checks for each changed package:
   `npm test --workspace <name> -- --coverage`, `npm run lint`, `npm run build --workspace <name>`.
   - Never run `npm install` over an existing `node_modules`. It can remove packages for other platforms from the lockfile.
6. `git push -u origin 4017-compliance-manager-phase2`
   - Publishes the branch to the fork. Skip this if the branch is already pushed and up to date.
7. `gh pr create --repo finos/architecture-as-code --draft --base main --head jimthompson5802:4017-compliance-manager-phase2 --title "feat(calm-hub): <phase 2 summary>" --body-file <file>`
   - Use `.github/pull_request_template.md` for the body. Put this at the top:
     `Stacked on #4141. Merge #4141 first. Review only the phase 2 changes: https://github.com/jimthompson5802/architecture-as-code/compare/4017-compliance-manager...4017-compliance-manager-phase2`
   - The PR title sets the release type and scope after the squash. Use a valid conventional commit.
   - GitHub does not enforce merge order. The draft state and this note are the only guards.

Optional: open a second PR inside the fork
(`gh pr create --repo jimthompson5802/architecture-as-code --base 4017-compliance-manager --head 4017-compliance-manager-phase2`).
It gives line-level review of phase 2 only. Link it from the upstream PR.

## Part 3: Keep both branches current with `upstream/main`

Merge. Do not rebase. A rebase changes the parent's SHAs and forces a force-push on both branches. The squash merges flatten the merge commits, so they do not clutter `main`.

Each time `upstream/main` has new commits:

8. `git fetch upstream`
9. In the worktree that has `4017-compliance-manager` checked out (`git worktree list` shows it):
   `git merge upstream/main && git push origin 4017-compliance-manager`
   - Updates #4141 with no force-push.
10. In the phase 2 worktree:
    `git merge 4017-compliance-manager && git push origin 4017-compliance-manager-phase2`
    - The same merge commit arrives through the parent, so the phase 2-only compare view stays clean. Do not merge `upstream/main` straight into phase 2.

After steps 9 and 10, run `npm ci` in each worktree before you run tests or builds. A lockfile change in `upstream/main` is likely.

When you add commits to #4141, repeat step 10.

### Alternative to steps 8 and 9: the GitHub "Update branch" button

For #4141, you can do steps 8 and 9 above or click the button. Both give the same result. Step 10 is the same for both.

| PR | Use the button? | Notes |
|---|---|---|
| #4141 (head `4017-compliance-manager`) | Optional. Use it instead of steps 8 and 9. | Use the default "Update with merge commit". Never use "Update with rebase": it changes the parent's SHAs. |
| Phase 2 PR | No | It merges `upstream/main` straight into phase 2. The two branches get different merge commits, and the phase 2-only compare view shows upstream changes. |

After you click the button on #4141, GitHub has a merge commit that your local branch lacks. Do step 10 against the remote branch:

```bash
git fetch origin
git merge origin/4017-compliance-manager      # in the phase 2 worktree
git push origin 4017-compliance-manager-phase2
```

- This needs no parent worktree. If you use the parent worktree, run `git pull` there first, or your next push is rejected.
- After step 10, phase 2 holds the parent's merge commit. The "out-of-date" banner on the phase 2 PR then goes away.
- Check the PR number and head branch before you click. The draft and fork messages look the same on both PRs.

## Part 4: Merge #4141, then update phase 2

A squash gives `main` one new commit with new SHAs. Phase 2 still holds the parent's original commits. The parent tip is the dividing line, so you must save it before #4141 merges.

Before #4141 merges:

11. Make sure phase 2 contains the parent's final tip, then tag it:
    ```bash
    git fetch origin
    git merge-base --is-ancestor origin/4017-compliance-manager 4017-compliance-manager-phase2 && echo OK
    git tag stacked-parent-tip origin/4017-compliance-manager
    ```
    - If the check fails, do step 10 first.
    - The fork may delete the branch on merge, and `git fetch --prune` removes `origin/4017-compliance-manager`. The tag keeps the SHA.
    - Do not rebase phase 2 before #4141 merges.

After #4141 merges:

12. `git fetch upstream && git fetch origin`
13. `git rebase --onto upstream/main stacked-parent-tip 4017-compliance-manager-phase2`
    - Replays only phase 2's own commits onto the new `main`. Fix conflicts, then `git rebase --continue`.
14. `git push --force-with-lease origin 4017-compliance-manager-phase2`
    - The history changed, so a force-push is needed. `--force-with-lease` refuses if someone else pushed.
15. Remove the "Stacked on" line from the PR body. The Commits tab now shows only phase 2's commits.
16. `gh pr ready <phase2-pr-number> --repo finos/architecture-as-code`
    - Takes the PR out of draft when it is ready for review.
17. `git tag -d stacked-parent-tip`

## Current state (2026-12-23)

- #4141 is a draft. Head `99ec86cf9` matches `origin/4017-compliance-manager`. 28 of 28 checks pass. It is `BLOCKED` only because a review is required.
- Phase 2 is 2 commits ahead of the parent and 0 behind. It is already pushed to `origin`.
- A fork PR (`jimthompson5802/architecture-as-code#4`, base `4017-compliance-manager`) was opened and then closed unmerged. No phase 2 PR exists in `finos/architecture-as-code`: step 7 is still to do.
- Both branches are 2 commits behind `upstream/main` (#4207 and #4202). A trial merge into the parent is clean. Do steps 8 to 10 and `npm ci`, then steps 5 to 7.
