# Selecting a threat model and rule set per architecture version

Notes from a code review of branch `4017-compliance-manager-phase2` at `5dec58358`. I read the code and the Hub extension docs. I did not build or run any of the changes.

## Current behaviour (what is fixed today)

| Choice | Current behaviour | Where |
|---|---|---|
| Threat model | `run.ts` loads the `threat-model` decorators on the version. It fails with 422 unless there is exactly one. | `calm-hub-extensions/compliance/src/run.ts` |
| Rule set | `loadRuleSet` reads one decorator at the fixed `ruleSetTarget`. The configured reviewer must have written it. The validator accepts only the pinned FINOS CCC catalog release. | `src/rule-set-store.ts`, `src/rule-set.ts` |
| Run form | `fields: []`, so it is a confirmation only. The run handler in `server.ts` ignores the form `input`. The sidecar has only the `tab` and `run` routes. | `extension.json`, `src/server.ts` |
| Report lookup | `latestReport` returns the report decorator with the highest Hub record ID for the version. It returns only the inner report. It discards the rule-set hash that the saved envelope holds. | `src/run.ts` |
| Report identity | The report stores the assessment ID and revision. The revision is the numeric Hub decorator record ID. | `src/run.ts`, `src/threat-model.ts` |
| Findings | The stored `unique-id` is `${assessment.id}:${threatId}`. The write loop looks up existing records by `threatId` alone, so two assessments with the same threat ID overwrite each other's findings. Threats that a rerun omits stay in the Hub. Nothing writes the `retired` status that the manifest hides. | `src/run.ts`, `extension.json` |
| Run order | The run saves the report first and then the findings one by one. A failed run can leave a new report with stale or partly updated findings. | `src/run.ts` |
| Diagram overlay | A decorator view matches only on `type` or `$schema`. The overlay has a `key` pointer but no `time` pointer, so `overlayByElement` groups by decorator `unique-id`. Findings of several assessments show together. | `calm-hub-ui/src/visualizer/overlay/overlayEngine.ts`, `extension.json` |
| Badges | `mapCompliance` makes one finding for each threat in the assessment. The badges come from the assessment, not from the rule set. The rule set changes only the report. | `src/mapper.ts` |

## Part 1: Changes inside `calm-hub-extensions/compliance`

| Area | Change | Hub support |
|---|---|---|
| **Run form** | Add two `choice` fields, `assessment` and `ruleSet`. | Hub forms support `choice` with `optionsFrom`. Hub checks only that the value is one line of text. The sidecar must validate both values. |
| **Options routes** | Add two read-only `GET` routes. One lists the version's threat-model decorators, labelled with flow and revision. The other lists the available rule sets. | Each route needs `readOnly`. It can use context names such as `{version}`. It returns at most 50 options. |
| **Sidecar** (`server.ts`) | Add the options routes to `routePattern`. Read the run `input`. On submit, revalidate the exact target, revision and reviewer. Do not trust the option values. | The routes use the same signed identity as `tab` and `run`. |
| **Run logic** (`run.ts`) | Replace "exactly one assessment" with "the selected one". Load the chosen rule set. Keep the reviewer and hash checks. | The assessment ID goes into the report and the finding key. |
| **Findings integrity** (`run.ts`) | Use assessment ID plus threat ID for both the stored key and the write lookup. Write `retired` for threats that a rerun omits. Publish the report only after all findings are saved, or record how a retry reconciles them. | The manifest already hides `retired`. |
| **Rule-set storage** (`rule-set-store.ts`) | One fixed target today. Several rule sets need one target per rule set, or one target with several revisions. | Hub already lists by `type` alone, with no `target`. A Nitrite test covers it and Mongo uses the same filter. I found no Mongo test with a real type. `HubClient.decorators` always requires a target, so add a type-only method. |
| **Report lookup** (`run.ts`) | `latestReport` takes the selected assessment and rule set. Match the exact version, assessment revision, and rule-set revision or hash. Return the hash with the report. | A saved report already records the assessment ID and revision. The envelope holds the hash. |
| **Older rule-set revisions** | Decide whether older revisions stay selectable. Normal lists return current records only. | Superseded revisions of a reserved decorator type are in the `/{id}/history` endpoint. **Not checked** in detail. |
| **Rule-set scope** | Limit the first selector to reviewed mappings for the pinned CCC catalog. Track other catalogs and frameworks under OQ-13. | The validator rejects any other catalog release, commit or URL. |
| **Compliance tab** (`blocks.ts`) | First increment: show the assessment and rule-set pair that the displayed report used. Browsing past reports, also for read-only users, is a separate feature. | The tab shows the latest report and gives the run form only to users with write access. Keep "missing report" different from "completed with no gaps". |
| **Manifest** (`extension.json`) | Declare the new form fields and routes. | |

## Part 2: Changes outside the compliance extension

### Why a Hub change is needed

- A decorator view matches only on `type` or `$schema` (`DecoratorViewMatch`).
- The overlay has no `time` pointer. So `overlayByElement` groups by decorator `unique-id`, not by `key`, and counts every finding of every run.
- Nothing in the UI knows which assessment the architect picked in the Compliance tab.

So, with several assessments on one version, the diagram shows a mix of their findings, whatever the tab's selection says. With one assessment, it shows that assessment's findings plus any threat that a later run omitted.

### `calm-hub-ui` and `calm-hub` changes (required for per-user selection)

| # | Change | Files | Why |
|---|---|---|---|
| 1 | Add a filter to the decorator-view manifest entry. For example, `match` could take a JSON Pointer into `data` and a value to compare. Each view that computes results must apply it. | Hub: `extension.schema.json` (`match` has `additionalProperties: false`) and the Java `Match` record in `ExtensionManifest.java`. UI: `visualizer/contracts/decorator-view-contracts.ts`, `matchesView` in `overlayEngine.ts`, `Drawer.tsx` (overlays and the evaluation list), `DecoratorViewDetails.tsx` (the inspector matches on its own) | The view must keep only the findings whose assessment ID equals the selected one. |
| 2 | Hold the selected assessment as UI state, for example a `?assessment=` query parameter. Scope it to the exact architecture version. Define what happens when the selection is missing or stale. | `hub/components/diagram-section/DiagramSection.tsx`; `visualizer/context/DecoratorOverlayContext.ts` | State must survive tab and version changes. Two users must be able to select different values. |
| 3 | Pass the selection into the overlay so the filter has a value to compare against. | `hub/Hub.tsx`; the overlay context. `useOverlayVisibility.ts` handles only legend toggles, so it is probably not the place. | The filter in change 1 needs the value. |
| 4 | Let an extension set the selection from a form field or a link in the tab. Define how a tab action updates it. | `service/extension-service.ts`; `designer-tab` block handling (**not checked** how block links set query parameters) | New Hub API for extensions. The documented context has only `namespace`, `resource`, `resourceType`, `resourceId`, `version` and `selectedElement`. |
| 5 | Test the isolation. Two selections on one version must not change each other. **Control evaluations** must behave as before. | `overlayEngine.test.ts`, `decoratorViews.test.ts`, `useOverlayVisibility.test.ts` | The design doc requires this check. |

Changes 1 to 3 are the first item in `potential-update-calm-hub-ui.md`.

The filter needs only the assessment selection. The rule-set choice changes the report, not the badges, so it needs no Hub UI change.

### `calm-hub` (Java) changes

The manifest schema is `calm-hub/src/main/resources/META-INF/calm-extensions/schema/0/extension.schema.json`, with the Java loader record `ExtensionManifest.Match`. A new `match` field needs a change in both (see change 1). No change is needed to list rule sets across targets.

### Docs that change with it

- `docs/docs/calm-hub/extension-points.md` and the decorator-views page: the new filter field and the selection context.
- `calm-hub-ui/AGENTS.md`, if the overlay contract changes.

### Release effect

`calm-hub/release.config.mjs` releases on the `calm-hub-ui` scope, so a `calm-hub-ui` change releases with `calm-hub`. The extension is not in the Docker publish workflow today.

## Suggested split

1. **Extension only.** Add the run selectors, the options routes and the report provenance (assessment revision, rule-set revision and hash). Make run and report lookup selection-aware. If this increment writes diagram badges, keep one explicitly published assessment per version and reconcile its findings on each rerun. The architect gets the choice. The diagram shows one assessment.
2. **Hub UI with multiple assessments.** Add findings for several assessments on one version together with the Hub selection filter (Part 2 changes 1 to 5), so the diagram and the report agree.

Do not ship several assessments per version in step 1. The finding key and the overlay grouping would mix or overwrite their findings.

## Related design points

- `potential-update-calm-hub-ui.md` states that per-user selection needs Hub support. Findings are published once per version and shared.
- OQ-13 (`4017-open-questions.md`) lists several rule sets in Hub, with the run form choosing one, as option (b), a follow-up after the first release. Phase 1 pins one reviewed CCC `0.1.0` rule set.
- Several rule sets need decisions on who may publish a rule set and how it is reviewed.

This was a static review. No builds or tests were run.
