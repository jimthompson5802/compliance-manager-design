# Proposed implementation plan for #4017

Implement US-01 through US-06 in `calm-hub-extensions/compliance` using the existing CALM Hub extension points. Store reports and threat findings through Hub's decorator API. Use one STRIDE assessment per architecture version and one pinned CCC release. Use a writable Hub with the decorator storage layout from ADR 0020.

See the [design](4017-proposed-design.md) and [architect stories](4017-compliance-user-stories.md). The [other persona stories](4017-compliance-user-stories-other-personas.md) cover CLI and MCP commands. [Potential UI updates](potential-update-calm-hub-ui.md) covers follow-up Hub UI work.

## Phase 0 — Agree on the MVP and fixtures

1. Get maintainer agreement. Name an implementation owner and a rule-set reviewer. Confirm the pinned CCC release, the initial STRIDE-to-CCC mappings, and the first rule-set version.
2. Prepare a writable Hub demo namespace with two versions of a sample architecture, a second architecture, and a STRIDE assessment for each version. Include Submit Payment with no declared controls.
3. Prepare control requirement schemas in Hub that declare CCC requirement IDs in `framework-mappings`. Cover some requirements and leave at least one uncovered. Merge the two current requirement fixture sets into one, and keep it in `fixtures/`. Add a setup script that publishes the schemas to the `demo-common-cloud-controls` domain in Hub. The maintainer runs it. The fixture architectures reference the resulting Hub URLs.
4. Clean up the CCC fixtures. Keep one CCC mapping file and record its source and release. Fold the alternative rules file into the base rules or drop it. Use a reviewed subset of the catalog.
5. Cover these cases:
   - **Declared:** a control whose schema declares the ID, at a permitted scope.
   - **Reuse existing:** a Hub schema declares the ID but the element does not use it.
   - **Define new:** no Hub schema declares the ID. Then add a schema that declares it and a control that uses it, and rerun without changing the rule set.
   - **Unmapped:** a threat with no mapping.
   - **Undetermined:** a missing field for each shipped applicability condition that can be undetermined.
   - **Not applicable:** an explicit mismatch.
   - A relationship target.
   - An unrecognized requirement URL and a disallowed scope.
   - Authorized, read-only and denied callers.
6. Keep one version with no saved report.

**Verify before implementation** — Review the scope, owners, pinned identifiers, and the expected outcome for each fixture element.

## Phase 1 — Mapper and rule set

[US-02](4017-compliance-user-stories.md#us-02-review-recommended-controls-by-threat)

1. Define and validate an immutable rule-set format. Include the rule-set version, the CCC threats for each assessed threat, CCC objectives, requirement IDs and names, recommended scope, applicability conditions, an optional preferred schema URL, and guidance. Package the reviewed initial rules.
2. Build the mapper as a pure function. Its inputs are the CALM document, a validated assessment, the rule set, and the Hub control requirement schemas with the CCC IDs they declare. Evaluate each threat only against the elements it names. **Declared** means a matching control exists. The mapper does not check configuration values.
3. Return **Declared**, **Reuse existing**, **Define new**, **Unmapped**, **Undetermined** or **Not applicable** per element. For **Undetermined**, name the missing field. Order results by threat. Include the assessment and revision, flow, CCC release, mapper and rule-set versions, matched signals, and matched schema URLs. Change the mapper version when behaviour changes.

**Mapping chain.** The rule set builds on three fixture files. Each assessed threat goes through three steps:

| Step | Maps | Source |
|---|---|---|
| 1 | A threat's STRIDE category to candidate CCC threats | `fixtures/threat-model/stride-to-ccc.yaml` |
| 2 | A CCC threat to its control objectives | `fixtures/mappings/finos-ccc-threat-control-objectives-v2026.11.json` |
| 3 | A control objective to CCC requirement IDs, with scope, applicability conditions and guidance | `fixtures/ccc-rules/4017-ccc-alternative-mapping-rules.yaml` |

Two gaps need work in this phase:

- **Objectives and requirements use different IDs.** Step 2 gives objective IDs such as `CCC.Core.CN02`. Step 3 uses requirement IDs such as `CCC.Core.CN02.AR01`. The mapping file has no requirement IDs. The rule set must say which requirements belong to each objective.
- **Steps 1 and 2 give many candidates.** For example, one CCC threat links to more than 10 objectives. A reviewer chooses the CCC threats for each assessed threat, and chooses the objectives to keep. The rule set records these choices. The mapper uses only the reviewed subset and never the full catalog.

**Verify the mapper** — Run the fixtures twice with AI disabled. Compare outcomes, evidence and ordering. Cover node and relationship targets and every outcome in phase 0. Verify that an **Undetermined** element stays visible when another element matches.

## Phase 2 — Thin end-to-end slice

[US-01](4017-compliance-user-stories.md#us-01-run-the-analysis-for-an-architecture-version) · [US-06](4017-compliance-user-stories.md#us-06-see-threat-findings-on-the-diagram)

Goal: one happy-path run on Submit Payment, from the designer to badges on the diagram.

1. Before the mapper work depends on it, publish one schema that has `framework-mappings` to the `demo-common-cloud-controls` domain. Confirm that Hub stores it and returns it unchanged. If Hub rejects it, choose another field that Hub accepts.
2. Scaffold the sidecar and `compliance/extension.json` with `hubApi: 0`. Install it at Hub startup and prove a namespaced route through the proxy.
3. Verify the signed Hub assertion on every route. This is the security boundary, so it ships in the slice.
4. Add a **Run compliance analysis** form on the exact version on screen. The run route does these steps:
   - Check that the caller can read the version and its assessment.
   - Resolve the one linked assessment and validate it.
   - Read control requirement schemas and the CCC IDs they declare from the configured domain list. **Declared** reads the exact version the architecture references. **Reuse existing** reads the latest version of each control.
   - Call the phase 1 mapper.
5. Reserve `compliance-report` and `compliance-threat-finding` for the service principal. Validate both payloads. Save the report. Upsert findings by threat. Register **Threat findings**: `identified` is amber and `retired` is hidden.
6. Add a basic **Compliance** tab. It shows the summary and an unpaged list of threats, elements and outcomes. It prompts for a run when no report exists.

Left out of the slice: paging, element filtering, drafts, the size check, the writer-metadata check, the lock, and detailed errors for invalid input.

**Verify the slice** — On a clean writable Hub, run Submit Payment with no declared controls. Confirm the badges appear on the diagram and the tab lists each threat's outcomes. Rerun and confirm that no findings are duplicated.

> Do not deploy the slice to a shared Hub. It writes before the size and writer checks exist. Finish phase 3 first.

## Phase 3 — Harden the run and publication

1. **Input checks.** Name the invalid field or unknown ID in each error. Reject a missing, wrong-version or ambiguous assessment, a schema violation, and an unknown flow, node or relationship ID. Write nothing on a rejection.
2. **Access.** Bind the assertion to the Hub, extension, route, scope, namespace, method, path, query and body. Enforce its lifetime and single use of the request ID. Use `callerPermissions` where the run route also needs read access.
3. **Writers.** Check `createdBy` and `updatedBy` on every report, including reports created before the reservation. Return the latest matching report by save order, with the decorator ID as a tie-breaker.
4. **Size and failures.** Check that the serialized report is at most 1 MiB before any write. Add a lock per exact version. Return a consistent error for validation, access, mapping, size and write failures.
5. **Retirement.** Set findings for removed threats to `retired`. Replace `applies-to` for a retained threat, so elements a threat no longer names are cleared.

**Verify the integration boundary** — Restart Hub and confirm it finds `compliance`. Run on a fixture version through the proxy. Confirm that read-only and denied callers cannot run. Test each invalid input separately: a missing, wrong-version and ambiguous assessment, a schema violation, and an unknown flow, node and relationship ID. Verify that each error identifies the field or ID and that no report or finding is written. Check rejection of invalid assertions, the audit entry, and request limits.

**Verify publication** — For Submit Payment with no declared controls, check these findings:
- Replay, tampering and flooding on Mobile App → API Gateway.
- Replay and flooding on API Gateway.
- Card data exposure on Payments DB.

Then remove API Gateway from replay's affected IDs and rerun. After a refresh, replay stays on the relationship and flooding stays on API Gateway. Remove replay from the assessment and rerun. Replay clears from the relationship.

**Verify writers and failures:**
- Confirm that Hub refuses direct report and finding writes from another namespace writer.
- Confirm that reports with wrong or missing writer metadata are ignored.
- Inject a write failure before the report save and verify that nothing is written.
- Inject a failure after some findings and verify that the error shows, a rerun leaves one finding per threat, and no duplicates remain.
- Verify the size error and that nothing is saved.
- Start two runs on one version together and verify that they run one at a time.

## Phase 4 — Complete the Compliance tab

[US-02](4017-compliance-user-stories.md#us-02-review-recommended-controls-by-threat) · [US-03](4017-compliance-user-stories.md#us-03-inspect-an-element)

1. Replace the unpaged list with a Hub paged table, with a stable order and a fixed page size. Bound each cell. Split long details into rows so all guidance stays available.
2. Filter by the exact selected CALM ID before paging, using the same lookup and access checks as the tab. A relationship threat shows on an endpoint only if it names that node.
3. Show the full detail for each outcome: the Hub requirement, scope and guidance for **Reuse existing**, the objective for **Define new**, the missing field for **Undetermined**, and the missing mapping for **Unmapped**. Show **No requirements apply** only for a confirmed outcome.
4. Keep the summary visible when a page fails, and allow a retry. Refresh the summary and table after a successful run. Check the UTF-8 size of each reply against the proxy limit.

**Verify in the browser** — Run the analysis for two architectures with their own assessments. With read access, open each report from its version and verify that selecting nodes and relationships filters the same report. Check that **Threat findings** toggles independently of **Control evaluations**. Confirm that a missing report differs from a completed report with no applicable requirements. Select an element named by an unmapped threat and one named by no mapped threat. Verify that the filtered findings show the threat and its missing mapping, even with zero requirement rows. If a shipped mapping can return **Undetermined**, confirm that selecting the affected element shows the missing field. Fail a page request and verify that the summary stays visible and the page can be retried.

## Phase 5 — Draft a control from the tab

[US-04](4017-compliance-user-stories.md#us-04-draft-a-reused-control) · [US-05](4017-compliance-user-stories.md#us-05-draft-a-new-control)

1. For **Reuse existing**, provide a request that includes the threat, element, requirement, rule-set version, scope, `requirement-url`, and guidance. Point the assistant to the existing control creation tool.
2. For **Define new**, provide a request that includes the threat, element, objective, intended mitigation, and why no Hub schema fits. Ask for a requirement schema that declares the CCC requirement ID in `framework-mappings`, and a configuration, labelled as a proposal. The architect publishes with the assistant and the existing Hub tools.

**Verify the drafts:**
- Automate checks on both generated requests for their required content.
- Run both cases with one assistant configured by `calm init-ai`.
- For **Reuse existing**, apply the draft to the test version and rerun with AI disabled. Verify that the same threat, requirement and element move to **Declared** and that the report references the new control.
- For **Define new**, verify that the draft is labelled a proposal. After the new requirement is published to the `demo-common-cloud-controls` domain and the control is added, verify that a rerun shows **Declared** with no rule-set change, and that the report names the new schema URL.

## Phase 6 — Packaging and release readiness

1. Document installation and operator settings in the extension. Include the supported catalog and rule-set versions, writer permissions, Hub-backed storage, the single active sidecar, the configured domain list, the demo schema setup script, how to publish control requirement schemas, and the assistant workflow.
2. Install in a fresh writable Hub with the type reservations, and run the setup script. Repeat the designer, access and writer checks. Measure representative reports against the 1 MiB decorator limit and check that Hub's decorator read permissions suit the report contents. Estimate namespace growth from saved reports and changed or retired findings. Document how a `global_admin` removes old histories. Explain that deletion removes the current record and all its revisions.
3. Record Hub-side schema validation and run recovery as post-MVP options.

**Verify large report display** — Save a report just under the 1 MiB limit whose inline table would exceed the proxy's default 1 MiB response limit. Open it as a read-only caller through the proxy. Check the first and last pages and verify that selecting an element filters the findings across pages. Fail a page request and verify that the summary stays visible and the page can be retried.

**Verify release readiness** — Review the clean-install demo, the storage measurements, and the results from the earlier checkpoints.

## CALM Hub references

- [Build and install a Hub extension](../../wt/4017-compliance-manager/docs/docs/tutorials/advanced/hub-extension.md)
- [Hub extension installation and limits](../../wt/4017-compliance-manager/docs/docs/calm-hub/index.md#extensions)
- [Extension scopes and signed identity](../../wt/4017-compliance-manager/docs/docs/calm-hub/extension-access.md)
- [Extension points and commands](../../wt/4017-compliance-manager/docs/docs/calm-hub/extension-points.md) and [Hub-rendered blocks](../../wt/4017-compliance-manager/docs/docs/calm-hub/extension-blocks.md)
- [Decorator targets, writer rules, and MCP tools](../../wt/4017-compliance-manager/docs/docs/calm-hub/mcp-and-api.md) and [built-in decorator views](../../wt/4017-compliance-manager/docs/docs/calm-hub/decorator-views.md#built-in-views)
