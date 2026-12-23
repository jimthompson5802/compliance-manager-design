# Phase 2 code review comments

Branch: `4017-compliance-manager-phase2`. Scope: `calm-hub-extensions/compliance/src` (run, Hub client, identity, server, mapper, rule set, assessment parsing, blocks, main) and the root, workflow and Java test changes. Not read: specs, `setup-demo-hub.mjs`, JSON schemas and fixtures, Dockerfile, README, `extension.json`. Tests were not run.

No defects found in the mapper, rule-set validation, assessment parsing or request verification.

## Open issues

| # | File | Issue | Detail |
|---|---|---|---|
| 1 | `hub-client.ts:39` | A 404 from a configured domain gets a misleading message | A domain in `CALM_COMPLIANCE_DOMAINS` that does not exist makes Hub return 404. The run fails as "Hub resource not found", which looks like a missing architecture, and the message does not name the domain. Fix: wrap the domain reads and return an error that names the domain. The plan's consistent-error list (Phase 3 step 4) does not clearly cover Hub read failures. |
| 2 | `hub-client.ts:87-98` | Requirement reads are sequential | A run makes 1 + 2N Hub requests one after another, for N controls in the configured domains, each with a 10-second timeout. Fine for the three demo controls; slow for a domain with hundreds. The tab read does not call `requirements()`, so only runs pay this cost. Fix: read controls with a concurrency limit, or cache the latest schemas. No phase covers it. |

## Handled by a later phase

| Issue | Where | Phase |
|---|---|---|
| Report saved before findings, so a failed finding write leaves a new report with stale findings | `run.ts:71-74` | 3, step 4 |
| Findings for removed threats stay `identified` and stay on the diagram | `run.ts:72` | 3, step 5 |
| Bare `catch` replaces every failure, including `Problem`, with a generic 422 and logs nothing | `run.ts:47` | 3, step 1 |
| Two runs on one version can create duplicate findings | `run.ts:64-74` | 3, step 4 (lock) |
| Body of up to 1 MB is buffered before the identity check | `server.ts:36` | 3, step 2 and request limits |
| An invalid newest report blocks the tab for that version | `run.ts:23` | 3, step 3 |
| Report lists control schema URLs from domains the reader may not access | `hub-client.ts:87-98` | 6, step 2 |

## Checked and not an issue

| Issue | Reason |
|---|---|
| `values.at(-1)` may not be the latest version | Hub orders versions with `SemanticVersionOrder.ASCENDING` (`1.9.0` before `1.10.0`). Not checked: `GitHubControlStore`. |
| Custom-ID lookup uses a path without `/api`, and reads one page | `MappingControllerResource` is mounted at `/calm`, so the path is correct. The endpoint is not paged. It hides archived architectures by default. |
| Missing `jti` is treated as one shared ID | Hub signs the claim, so a missing `jti` is not a realistic input. |
| `-SNAPSHOT` version suffix | Speculative. |

## Decision

`scripts/build-workflow-paths.test.mjs` skips `sandbox` (line 174). Left as it is, on the owner's instruction.
