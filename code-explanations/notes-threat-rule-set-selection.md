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
