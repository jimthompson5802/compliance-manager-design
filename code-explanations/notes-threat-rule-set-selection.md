# Selecting a threat model and rule set per architecture version

Notes from a code review of branch `4017-compliance-manager-phase2`. I read the code and the Hub extension docs. I did not build or run any of the changes.

## Current behaviour (what is fixed today)

| Choice | Current behaviour | Where |
|---|---|---|
| Threat model | `run.ts` loads the `threat-model` decorators on the version. It fails with 422 unless there is exactly one. | `calm-hub-extensions/compliance/src/run.ts` |
| Rule set | `loadRuleSet` reads one decorator at the fixed `ruleSetTarget`. The configured reviewer must have written it. | `src/rule-set-store.ts` |
| Run form | `fields: []`, so it is a confirmation only. | `extension.json` |
| Report lookup | `latestReport` returns the newest `compliance-report` for the version. | `src/run.ts` |
| Findings | Keyed `${assessment.id}:${threatId}`. They are written with no assessment filter on the version. | `src/run.ts` |
| Diagram overlay | A decorator view matches only on `type` or `$schema`. The overlay shows the findings of whichever run wrote last. | `calm-hub-ui/src/visualizer/overlay/overlayEngine.ts` |

## Part 1: Changes inside `calm-hub-extensions/compliance`

| Area | Change | Hub support |
|---|---|---|
| **Run form** | Add two `choice` fields, `assessment` and `ruleSet`. | Hub forms support `choice` with `optionsFrom`. Hub checks only that the value is one line of text. The sidecar must validate both values. |
| **Options routes** | Add two read-only `GET` routes. One lists the version's threat-model decorators, labelled with flow and revision. The other lists the available rule sets. | Each route needs `readOnly`. It can use context names such as `{version}`. It returns at most 50 options. |
| **Run logic** (`run.ts`) | Replace "exactly one assessment" with "the selected one". Load the chosen rule set. Keep the reviewer and hash checks. | The assessment ID goes into the report and the finding key. Without it, two assessments on one version overwrite each other's findings. |
| **Rule-set storage** (`rule-set-store.ts`) | One fixed target today. Several rule sets need one target per rule set, or one target with several revisions. | Hub's read query allows only `A-Za-z0-9_/.-` in a target. **Unverified:** whether a list by `type` works across targets. |
| **Report lookup** (`run.ts`) | `latestReport` takes the selected assessment and rule set. | A saved report already records the assessment ID and the rule-set version and hash. |
| **Compliance tab** (`blocks.ts`) | Add the same two pickers, or show which pair the displayed report used. | Keep "missing report" different from "completed with no gaps". |
| **Manifest** (`extension.json`) | Declare the new form fields and routes. | |

## Part 2: Changes outside the compliance extension

### Why a Hub change is needed

- A decorator view matches only on `type` or `$schema` (`DecoratorViewMatch`).
- `overlayByElement` takes every decorator of that type on the version and counts the newest one per `key` for each element.
- Nothing in the UI knows which assessment or rule set the architect picked in the Compliance tab.

So the diagram shows the last run's findings, whatever the tab's selection says.

### `calm-hub-ui` changes (required for per-user selection)

| # | Change | Files | Why |
|---|---|---|---|
| 1 | Add a filter to the decorator-view manifest entry. For example, `match` could take a JSON Pointer into `data` and a value to compare. | `visualizer/contracts/decorator-view-contracts.ts`; `matchesView`, which `overlayEngine.ts` calls | The view must keep only the findings whose assessment ID equals the selected one. |
| 2 | Hold the selected assessment as UI state, for example a `?assessment=` query parameter. | `hub/components/diagram-section/DiagramSection.tsx`; `visualizer/context/DecoratorOverlayContext.ts` | State must survive tab and version changes. Two users must be able to select different values. |
| 3 | Pass the selection into the overlay so the filter has a value to compare against. | `visualizer/overlay/useOverlayVisibility.ts`; `hub/Hub.tsx`; the overlay context | The filter in change 1 needs the value. |
| 4 | Let an extension set the selection from a form field or a link in the tab. | `service/extension-service.ts`; `designer-tab` block handling (**not checked** how block links set query parameters) | New Hub API for extensions. The documented context has only `namespace`, `resource`, `resourceType`, `resourceId`, `version` and `selectedElement`. |
| 5 | Test the isolation. Two selections on one version must not change each other. **Control evaluations** must behave as before. | `overlayEngine.test.ts`, `decoratorViews.test.ts`, `useOverlayVisibility.test.ts` | The design doc requires this check. |

Changes 1 to 3 are the first item in `potential-update-calm-hub-ui.md`.

### `calm-hub` (Java) changes

None found that are required. Two items need checking:

- **Manifest validation.** Hub loads the extension manifest at startup. If the view filter is a manifest field, the Java loader must accept it. I did not find where the manifest schema is defined.
- **Listing rule sets across targets.** `DecoratorResource` takes `target` and `type` as query parameters. I did not verify that a list by `type` alone works across targets.

### Docs that change with it

- `docs/docs/calm-hub/extension-points.md` and the decorator-views page: the new filter field and the selection context.
- `calm-hub-ui/AGENTS.md`, if the overlay contract changes.

### Release effect

`calm-hub/release.config.mjs` releases on the `calm-hub-ui` scope, so a `calm-hub-ui` change releases with `calm-hub`. The extension is not in the Docker publish workflow today.

## Suggested split

1. **Extension only.** Add the form fields and options routes. Make run and report lookup selection-aware. Key findings by assessment and rule set. The architect gets the choice. The diagram shows the last run's findings.
2. **Hub UI later.** Make the **Threat findings** overlay follow the selected assessment (Part 2 changes 1 to 5).

## Related design points

- `potential-update-calm-hub-ui.md` states that per-user selection needs Hub support. Findings are published once per version and shared.
- OQ-13 (`4017-open-questions.md`) lists several rule sets in Hub, with the run form choosing one, as option (b), a follow-up after the first release. Phase 1 pins one reviewed CCC `0.1.0` rule set.
- Several rule sets need decisions on who may publish a rule set and how it is reviewed.

## Review against phase 2 (`5dec58358`)

The notes correctly describe the single-assessment requirement, fixed rule-set target, confirmation-only form, and report lookup by highest Hub decorator ID. The main correction is that the diagram can show a mix of findings from several runs. That affects how the work can be split.

| Area | What the code says | Recommended change to the notes |
|---|---|---|
| **Findings and overlay** | The stored `unique-id` contains the assessment ID, but the write loop looks up existing records by `threatId` alone. Two assessments with the same threat ID can overwrite each other’s findings. Threats omitted from a rerun stay visible. The overlay has no `time` pointer, so it groups by decorator `unique-id` and can show findings from multiple runs. [Run writes](../../wt/4017-compliance-manager-phase2/calm-hub-extensions/compliance/src/run.ts#L54) · [Overlay grouping](../../wt/4017-compliance-manager-phase2/calm-hub-ui/src/visualizer/overlay/overlayEngine.ts#L130) | Describe the mixed overlay explicitly. Use assessment identity plus threat ID for both the stored key and the write lookup. Retire removed threats. Keep rule-set selection for reports, as the related design proposes. Today the badges show identified threats and their affected elements, which come from the assessment. |
| **Report identity and publication** | The report stores the assessment ID and revision. The revision is the numeric Hub decorator record ID. The saved envelope also stores the rule-set hash, which `latestReport` discards when it returns the inner report. The sidecar computes the hash for provenance. It saves the report before writing the findings, so a failed run can leave a new report alongside stale or partially updated badges. [Run and report lookup](../../wt/4017-compliance-manager-phase2/calm-hub-extensions/compliance/src/run.ts#L20) | Match the exact architecture version, assessment revision, and rule-set revision or content hash. Specify when a run becomes visible as complete and how a retry reconciles findings. |
| **Rule-set discovery and scope** | Hub already supports `?type=compliance-rule-set` without `target` in Mongo and Nitrite. Normal lists return current records. Superseded revisions of reserved decorators are available through the history endpoint. The validator still pins FINOS CCC and its catalog release. [Decorator API](../../wt/4017-compliance-manager-phase2/calm-hub/src/main/java/org/finos/calm/resources/DecoratorResource.java#L73) · [Type-only test](../../wt/4017-compliance-manager-phase2/calm-hub/src/test/java/org/finos/calm/store/nitrite/TestNitriteDecoratorStoreShould.java#L97) · [Catalog validation](../../wt/4017-compliance-manager-phase2/calm-hub-extensions/compliance/src/rule-set.ts#L85) | Mark type-only discovery as verified by inspection. Decide whether older revisions remain selectable. Limit the first selector to reviewed mappings for the pinned CCC catalog and track additional catalogs or frameworks under OQ-13. |
| **Sidecar and tab** | `server.ts` accepts only `tab` and `run`, and the run handler ignores the form’s `input`. The tab shows the latest report and gives the run form only to users with write access. [Sidecar routes](../../wt/4017-compliance-manager-phase2/calm-hub-extensions/compliance/src/server.ts#L30) · [Tab blocks](../../wt/4017-compliance-manager-phase2/calm-hub-extensions/compliance/src/blocks.ts#L4) | Add `server.ts` to the plan. Have the authenticated options routes search and return valid choices. Revalidate the exact target, revision, and reviewer on submit. For the first increment, show the pair used by the displayed report. Treat browsing past reports, including for read-only users, as a distinct feature. |
| **Hub selection contract** | A new manifest `match` field requires changes to Hub’s strict JSON schema and Java `Match` record. `useOverlayVisibility` handles legend toggles. The drawer and lens compute overlays, and the inspector matches decorators separately. [Manifest schema](../../wt/4017-compliance-manager-phase2/calm-hub/src/main/resources/META-INF/calm-extensions/schema/0/extension.schema.json#L721) · [Java record](../../wt/4017-compliance-manager-phase2/calm-hub/src/main/java/org/finos/calm/domain/extensions/ExtensionManifest.java#L516) · [Drawer](../../wt/4017-compliance-manager-phase2/calm-hub-ui/src/visualizer/components/drawer/Drawer.tsx#L117) · [Inspector](../../wt/4017-compliance-manager-phase2/calm-hub-ui/src/hub/components/inspector/DecoratorViewDetails.tsx#L11) | Put the filter where each affected view computes its results. Define how a tab action updates the selection, how it is scoped to the exact architecture version, and what happens when the selection is missing or stale. Test that two users can select different assessments without affecting each other or **Control evaluations**. |

**Recommended split.** Ship the run selectors and report provenance as extension-only work. If that increment writes diagram badges, keep one explicitly published assessment per version and reconcile its findings on rerun. Add findings for multiple assessments together with the Hub selection filter, so the diagram and report can agree.

This was a static review. No builds or tests were run.
