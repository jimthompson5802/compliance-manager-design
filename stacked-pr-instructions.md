# Stacked PR: phase 2 on top of #4141

Situation:

- #4141 (draft, `finos/architecture-as-code`): head is `4017-compliance-manager` on the fork (`origin`).
- Phase 2 branch: `4017-compliance-manager-phase2`, based on `4017-compliance-manager`.
- Goal: phase 2 is visible to maintainers as a draft PR. Reviewers see as few commits as possible. Both branches stay current with `upstream/main`.

Limit: #4141's head branch is on the fork, so it cannot be the base of a PR in `finos/architecture-as-code`. The phase 2 PR targets `main`. Its Commits tab also lists #4141's commits. Give reviewers the phase 2-only compare link (step 7).

## Part 1: Check the starting state

1. `git fetch upstream && git fetch origin`
   - Updates the local copy of both remotes.
2. `gh pr view 4141 --repo finos/architecture-as-code --json headRefName,headRefOid,isCrossRepository,isDraft`
   - Confirms the head is `4017-compliance-manager` on the fork. `headRefOid` should match `git rev-parse origin/4017-compliance-manager`.
3. `git merge-base --is-ancestor origin/4017-compliance-manager 4017-compliance-manager-phase2 && echo "phase2 contains parent"`
   - Confirms phase 2 is built on the parent's current tip.
4. `git log --oneline upstream/main..4017-compliance-manager-phase2`
   - Lists #4141's commits, then phase 2's commits. This is what the phase 2 PR's Commits tab shows.

## Part 2: Create the phase 2 draft PR

5. Run the pre-push checks for each changed package:
   `npm test --workspace <name> -- --coverage`, `npm run lint`, `npm run build --workspace <name>`.
6. `git push -u origin 4017-compliance-manager-phase2`
   - Publishes the branch to the fork.
7. `gh pr create --repo finos/architecture-as-code --draft --base main --head jimthompson5802:4017-compliance-manager-phase2 --title "feat(calm-hub): <phase 2 summary>" --body-file <file>`
   - Use `.github/pull_request_template.md` for the body. Put this at the top:
     `Stacked on #4141. Merge #4141 first. Review only the phase 2 changes: https://github.com/jimthompson5802/architecture-as-code/compare/4017-compliance-manager...4017-compliance-manager-phase2`
   - GitHub does not enforce merge order. The draft state and this note are the only guards.

Optional: open a second PR inside the fork
(`gh pr create --repo jimthompson5802/architecture-as-code --base 4017-compliance-manager --head 4017-compliance-manager-phase2`).
It gives line-level review of phase 2 only. Link it from the upstream PR.

## Part 3: Keep both branches current with `upstream/main`

Merge. Do not rebase. A rebase changes the parent's SHAs and forces a force-push on both branches.

Each time `upstream/main` has new commits:

8. `git fetch upstream`
9. In the worktree that has `4017-compliance-manager` checked out (`git worktree list` shows it):
   `git merge upstream/main && git push origin 4017-compliance-manager`
   - Updates #4141 with no force-push.
10. In the phase 2 worktree:
    `git merge 4017-compliance-manager && git push origin 4017-compliance-manager-phase2`
    - The same merge commit arrives through the parent, so the phase 2-only compare view stays clean. Do not merge `upstream/main` straight into phase 2.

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

## Part 4: After #4141 merges

Finos probably squash-merges, so the parent's commits do not match `main`. The parent tip is the dividing line.

11. `git fetch upstream`
12. `git rebase --onto upstream/main origin/4017-compliance-manager 4017-compliance-manager-phase2`
    - Replays only phase 2's own commits onto the new `main`. Fix conflicts, then `git rebase --continue`.
13. `git push --force-with-lease origin 4017-compliance-manager-phase2`
    - The history changed, so a force-push is needed. `--force-with-lease` refuses if someone else pushed.
14. Remove the "Stacked on" line from the PR body. The Commits tab now shows only phase 2's commits.
15. `gh pr ready <phase2-pr-number> --repo finos/architecture-as-code`
    - Takes the PR out of draft when it is ready for review.

If #4141 is merged with a merge commit (not a squash), skip step 12. A plain `git merge upstream/main` is enough.
