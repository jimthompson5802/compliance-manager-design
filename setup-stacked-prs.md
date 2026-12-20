# Stacked PRs for #4017

One PR for each phase of the [plan](docs/4017-compliance-plan.md). Each PR builds on the one before it.

## Branch stack

| PR | Phase | Branch | Base |
|---|---|---|---|
| 1 | 0 | `4017-compliance-manager` (current) | `upstream/main` |
| 2 | 1 | `4017-phase1-mapper` | PR 1 branch |
| 3 | 2 | `4017-phase2-slice` | PR 2 branch |
| 4 | 3 | `4017-phase3-hardening` | PR 3 branch |
| 5 | 4 | `4017-phase4-tab` | PR 4 branch |
| 6 | 5 | `4017-phase5-drafts` | PR 5 branch |
| 7 | 6 | `4017-phase6-release` | PR 6 branch |

## Rules

- Create a phase's branch and worktree only when you start that phase.
- Create each branch from the tip of the previous branch, never from `main`.
- Commit phase work only on that phase's branch.
- Use the PR template in `.github/pull_request_template.md` and a conventional title, for example `feat(compliance): add the mapper and rule set`.
- Never merge a PR before the PR below it.

## 1. Open PR 1 (Phase 0)

From the worktree `/Users/jim/Desktop/finos/wt/4017-compliance-manager`:

```bash
git fetch upstream
git push -u origin 4017-compliance-manager
gh pr create --repo finos/architecture-as-code \
  --base main --head jimthompson5802:4017-compliance-manager \
  --title "feat(compliance): ..." --body-file <body>
```

## 2. Create the next branch when you start a phase

Use one worktree for each phase. The current branch is in `/Users/jim/Desktop/finos/wt/4017-compliance-manager`. The example is for Phase 1. Run it when you start Phase 1:

```bash
# from the root of the Phase 0 worktree, so that ../ is /Users/jim/Desktop/finos/wt
git worktree add ../4017-phase1-mapper -b 4017-phase1-mapper 4017-compliance-manager
cd ../4017-phase1-mapper
npm ci
# ...do the phase work, commit...
git push -u origin 4017-phase1-mapper
```

This creates the new branch from the Phase 0 branch and checks it out in a new folder. For Phase 2, use `4017-phase1-mapper` as the start point, and so on.

Things to know:

- **One branch, one worktree.** Git refuses to check out a branch that another worktree holds. To rebase `4017-phase1-mapper`, run the command in the Phase 1 worktree. You do not need to switch branches in the Phase 0 worktree.
- **`node_modules` is not shared.** Each worktree needs its own `npm ci`. Never run `npm install` over an existing `node_modules` (see `AGENTS.md`). The Node version must be 26.
- **Fix a lower PR.** Make the fix in that phase's worktree. Then rebase each worktree above it, in order.
- **Clean up after a merge.** Run `git worktree remove` on the merged branch's folder before you delete its branch. Run it from a different worktree, not from the one you remove. Git does not delete a branch that a worktree has checked out.
- **Do not use the stash.** The stash stack is shared by all worktrees. Use a temporary WIP commit instead.
- **Design documents.** They are outside the repository, in `compliance-manager-design`. Every worktree can use them without a copy.

## 3. Open a stacked PR

GitHub only accepts a base branch that is in the **same repository** as the PR. A fork branch cannot be the base of a PR in `finos/architecture-as-code`. Two options:

| Option | How | Use when |
|---|---|---|
| **A. Review in your fork (recommended)** | Open PR 2 to 7 in `jimthompson5802/architecture-as-code`. Set the base to the previous phase branch. The diff then shows one phase only. | You want phase-sized reviews before the upstream PR exists |
| **B. Wait** | Push the branch. Open the upstream PR against `main` after the PR below it merges. | Maintainers want only one open PR at a time |

Option A command:

```bash
gh pr create --repo jimthompson5802/architecture-as-code \
  --base 4017-compliance-manager --head 4017-phase1-mapper \
  --title "feat(compliance): ..." --body-file <body>
```

In each stacked PR description, add a line: "Stacked on #<previous PR>. Review only the last commits."
When the PR below merges upstream, open the upstream PR for this phase (see step 5).

## 4. Change a lower PR (review feedback)

Fix the lower branch in its own worktree, then rebase each branch above it in its own worktree:

```bash
cd /Users/jim/Desktop/finos/wt/4017-compliance-manager
# ...fix, commit, push...

cd ../4017-phase1-mapper
git rebase 4017-compliance-manager
git push --force-with-lease

cd ../4017-phase2-slice
git rebase 4017-phase1-mapper
git push --force-with-lease
```

Repeat for each branch above, in order. Do not switch branches inside a worktree.

Do not use `git rebase --update-refs` with worktrees. It skips each branch that another worktree has checked out.

Do not rebase a branch while it has uncommitted work in its worktree. Commit first.

## 5. After a PR merges upstream

FINOS squash-merges. A squash gives the lower commits a new SHA, so a plain rebase repeats them. Use `--onto` with the old tip of the merged branch:

Save the old tip of each branch before you rebase it. The branch above needs that SHA as its old base.

```bash
cd ../4017-phase1-mapper
git rev-parse HEAD   # save this SHA as OLD_PHASE1
git fetch upstream
git rebase --onto upstream/main 4017-compliance-manager
git push --force-with-lease origin 4017-phase1-mapper
```

Then:

1. Open the upstream PR from `jimthompson5802:4017-phase1-mapper` to `finos/architecture-as-code:main`. With option A, close the fork PR for this phase. Its base is the old merged branch.
2. In the worktree of the next branch up, run `git rebase --onto 4017-phase1-mapper <OLD_PHASE1>`. Save that branch's own old tip first, then repeat up the stack, one branch at a time. Push each with `--force-with-lease`. If you forgot to save a SHA, find it with `git reflog`.
3. Remove the merged worktree, then delete the merged branch: `git worktree remove <folder>`, `git branch -D 4017-compliance-manager` and `git push origin --delete 4017-compliance-manager`.

If the merged branch was already deleted, use its last SHA instead of its name: `git rebase --onto upstream/main <old-tip-sha>`.

## 6. Checks before each push

- Run the phase's tests, lint and build (see the pre-commit checklist in `AGENTS.md`).
- Run `git log --oneline <previous-branch>..HEAD` and confirm that only this phase's commits show.
- Add "(complete)" to each finished step in the plan and update the phase progress notes.

## Notes

- The Phase 1 PR deletes the old mapper model, and Phase 2 adds the sidecar. Keep each in its own PR so the diffs stay small.
- Do not deploy Phase 2 alone to a shared Hub. It lacks the checks from Phase 3 (see the plan).
- Commit scopes drive the release. Check `calm-hub/release.config.mjs` before you pick a scope for the Phase 2 PR, which touches the Hub extensions build.
