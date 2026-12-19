# Proposed implementation plan for #4017

Implement US-01 through US-05 in `calm-hub-extensions/compliance` using the existing CALM Hub extension points. Store reports, threat findings, and publication progress through Hub’s decorator API. The compliance extension validates its decorator payloads for the MVP. Use one STRIDE assessment per architecture version and one pinned CCC catalog release.

Use the [approved design](4017-proposed-design.md) and [architect stories](4017-compliance-user-stories.md) for the release checkpoints below. See the [other persona stories](4017-compliance-user-stories-other-personas.md) for control-evaluation publication and CLI/MCP commands, and [potential UI updates](potential-update-calm-hub-ui.md) for follow-up Hub UI work.

## Phase 0 — Agree on the MVP and fixtures

1. Obtain maintainer agreement and name an implementation owner and a rule-set reviewer and maintainer. Confirm the proposed FINOS Common Cloud Controls (CCC) catalog release, requirement subset, and first rule-set version. Review CALMGuard's framework guidance and deterministic triggers against that catalog before incorporating them.
2. Use the compliance designer tab for node and relationship inspection and the existing decorator view for threat badges. Include the Submit Payment STRIDE assessment and a version with no declared controls.
3. Prepare a writable Hub demo namespace with two versions of a sample architecture and a second architecture. Give each fixture version its own STRIDE assessment. Agree on expected results for a matched control that passes, a matched control that fails configuration, an applicable element missing a control, and an element outside the rule's scope. Include a relationship case, matched controls with missing inline evidence and external-only configuration, and a second version with no report. Use the [sample CCC rules](../ccc-rules/4017-ccc-mapping-rules.yaml) as fixture examples. Prepare authorized, read-only, and denied callers for access checks.

**Verify before implementation** — Review the agreed scope, named owners, pinned catalog and rule-set identifiers, and the expected result for each fixture element.

## Phase 1 — Build the deterministic mapper

[Other personas US-10](4017-compliance-user-stories-other-personas.md#us-10-reproduce-and-explain-a-mapping-result)

1. Define and validate the immutable rule-set file format. Include framework release, rule-set version, requirement ID and name, rule ID, applicability predicates, accepted `requirement-url` values, permitted control scopes, threat mappings, remediation guidance, and declared configuration checks. Package the reviewed initial rules.
2. Implement a pure mapper over the exact CALM document, validated STRIDE assessment, and rule set for the pinned CCC release. Start with each threat and its affected CALM IDs. Evaluate requirement applicability and permitted control scopes using the rule's node type, relationship type, protocol, and metadata data-classification predicates. Match controls by accepted URL and allowed scope. Allow architecture-level controls to cover elements only where the rule permits it. Read the matched requirement entry’s inline `config` with the checks packaged in the rule set. Use `requirement-url` for matching, without fetching it, and record `config-url` without resolving it.
3. Emit a stably ordered report by threat with source assessment and revision, flow, affected IDs, unmapped threats, framework release, required mapper version, rule-set identity, architecture and rule-set digests, matched signals, scoped control references, gaps, and configuration outcomes with findings. A requirement is **Gap** if an applicable target lacks a matching control, **Mapped** if all applicable targets have matches, and **Not applicable** if no targets apply. A matched control still counts toward coverage when a configuration check fails, lacks required inline evidence, or is unevaluated because its only configuration is external. Record those outcomes and reasons separately. Advance the mapper version when evaluation behavior changes.

**Verify the mapper** — Run the fixtures twice with AI disabled and compare statuses, ordering, controls, evidence, and gaps. Review automated coverage for matching and missing controls, scope and URL matching, and both sides of every applicability trigger in the shipped rules. Verify passing and failing inline values, missing inline evidence, and external-only configuration. Re-run the external-only fixture after changing the content at its URL and verify identical findings and zero URL fetches by the mapper. For CALM 1.2, verify model validation rejects requirement entries with both configuration forms or neither.

## Phase 2 — Install the sidecar and enforce caller access

[Architect US-01](4017-compliance-user-stories.md#us-01-run-the-mapping-for-an-architecture-version)

1. Scaffold the sidecar and register a minimal `compliance/extension.json` with `hubApi: 0`. Install it at Hub startup using the tutorial's extension directory, backend URL, signing keys, and JWKS setup. Prove a namespaced route through the Hub proxy before wiring in the mapper.
2. Verify signed Hub assertions on every route using Hub's JWKS. Bind the assertion to the configured Hub and extension, route and scope, namespace, request method, path, query, and body. Enforce token lifetime and single use of the request ID.
3. Define a namespaced write route for runs and read routes for reports. Use `callerPermissions` where the run route also needs to check read access. Validate inputs for every caller. Check that the caller can read the requested architecture version and STRIDE assessment before using least-privilege service credentials. Use the checked namespace and require an exact version. Resolve the single STRIDE assessment linked to that version and use the pinned CCC release for both runs and report lookup. Reject runs with a missing, invalid, wrong-version, or ambiguous assessment before evaluation or publication.
4. Connect the run route to the mapper once authorization and exact-version retrieval work. Give each new run a stable ID that retries carry for the same exact version. Add a resume operation that identifies the original run and checks caller access again. Use a fresh signed Hub request for each call. Define consistent errors for assessment validation, inaccessible targets, mapping failures, and an unfinished publication that blocks a fresh run. Exercise the routes on an authenticated Hub so the tests cover real caller permissions.

**Verify the integration boundary** — Restart Hub and confirm it discovers `compliance`. Run against an explicit fixture version via the proxy. Confirm read-only and denied callers cannot run it. Reject missing, invalid, wrong-version, and ambiguous assessments and verify that rejected requests produce no report or decorator. Check rejection of invalid assertions, the extension audit entry for a run, and configured request limits.

## Phase 3 — Save reports and publish threat findings

[Architect US-05](4017-compliance-user-stories.md#us-05-see-threat-findings-on-the-architecture-diagram) · [Decorator storage and validation](4017-proposed-design.md#decorator-storage-and-validation)

1. Define and validate the extension-owned schemas for reports, threat findings, and publication progress. Use a writable Hub and configure the extension’s writer. Store each completed mapping report as a `compliance-report` decorator with the canonical target for the exact version. Query Hub by namespace, type, and exact version target. Match reports using the assessment ID resolved for that version and the pinned CCC release. Enforce caller access and return the most recently saved match by persisted save order, with the report’s Hub decorator ID as a stable tie-breaker. Retain earlier reports for run recovery and retries. Compare the stored assessment revision, input digests, and mapper version with the current ones to detect stale results.
2. Reserve `compliance-threat-finding` for the Compliance Manager service principal in Hub configuration. Give the principal namespace write access where it publishes. Register **Threat findings** to match that type, map `identified` to amber, and hide `retired`. Publish one current finding per threat and exact architecture version. Include the source assessment and threat references and that threat’s exact CALM IDs in top-level `applies-to`. Include threats with no declared controls or framework mapping.
3. Deploy one active sidecar per Hub. Serialize work for the exact architecture version and check stored progress before starting a run. After mapping succeeds, record publication intent in a compact progress decorator with the run ID. Save the report with that ID, then update progress with the report's Hub decorator ID before writing findings. Recover a missing report link by looking up the exact version and run ID. If the report was never saved and the sidecar can confirm that outcome, close the run as failed and allow a fresh run.
4. Resume from the saved report. Use the run ID to reconcile report and progress creates and the stable threat identity to reconcile finding creates. If a create's outcome is still unknown, keep publication incomplete until it can be confirmed. A retry of a completed run returns the saved result without writing findings. Update changed findings by their current Hub record ID and skip unchanged findings. Replace the affected IDs for retained threats and set resolved or removed threats to `retired`. Track the new current ID Hub returns for an update. Mark the report as published after confirming all intended changes. The diagram can show partial results until publication finishes and the diagram refreshes.

**Verify persistence and recovery** — Confirm that the service principal can publish and retire findings with namespace write access and that Hub refuses direct finding writes from an unlisted namespace writer. For Submit Payment with no declared controls, verify replay, tampering, and flooding on Mobile App → API Gateway, replay and flooding on API Gateway, and card data exposure on Payments DB. Remove API Gateway from replay’s affected IDs and rerun. After refresh, replay remains on the relationship and flooding remains on API Gateway. Remove replay from the assessment and verify that replay clears from the relationship. Open the saved report with read access and confirm that publication stays unchanged.

**Verify interrupted publication**

- Lose the response after Hub accepts a finding create. Restart the sidecar and check for **Publication incomplete** and the partial-results warning. Confirm that a fresh run for that version is deferred and that another version can proceed. Resume and verify one current finding per threat, stale results cleared, **Published** status, and the full set on the next diagram refresh.
- Stop the sidecar after saving the report and before recording its Hub ID in progress. Resume and verify that the original report is linked and reused. Repeat with an assessment edit after the interruption and verify that resume uses the saved report.
- For Submit Payment, publish run A, edit the assessment without changing its ID, then save run B and interrupt its publication. Reopen the tab as a reader and verify that it shows B with **Publication incomplete** and the partial-results warning. Edit the assessment again, then resume B as a writer. When publication completes, verify that the tab shows B as both **Published** and **Stale**.
- Rerun with identical inputs and verify that the latest saved report opens. Change only the mapper version and verify that the saved report displays **Stale**.
- Complete runs A and B in order, then retry A with its original run ID. Verify that the request returns A's saved result and leaves B's findings and publication status intact.

## Phase 4 — Wire the designer workflow

[Architect US-01](4017-compliance-user-stories.md#us-01-run-the-mapping-for-an-architecture-version) · [Architect US-02](4017-compliance-user-stories.md#us-02-review-framework-coverage-in-the-designer) · [Architect US-03](4017-compliance-user-stories.md#us-03-inspect-requirements-for-a-node-or-relationship)

1. Add a resource-targeted **Run compliance mapping** form. Bind it to the version on screen. Show that version’s assessment and the pinned CCC release. For an unfinished publication, show its status in place of the fresh run form. For an interrupted run, offer authorized writers a **Resume publication** form bound to the original run. Verify that the Hub form flow carries the run ID on retries.
2. Render the **Compliance** tab using Hub blocks. Use the exact architecture version from the designer-tab context to load the latest matching report through the read route. Defer the report picker. Show the assessment, flow, pinned CCC release, and coverage by threat. Use the progress record to show **Publishing findings**, **Publication incomplete**, or **Published** for its report. If a publication is unfinished, identify its report when available. Warn that the diagram may show partial results during publication or after an interruption. Show missing framework mappings, gaps, mapped and inapplicable requirements, and configuration outcomes. Show **Stale** independently of publication status. Prompt for a run if no report matches. Distinguish a failed run from a completed run with zero gaps.
3. Use the existing designer-tab selection context to filter the same report and show requirements, controls, threats, and guidance for the selected node or relationship. Match the exact CALM ID so endpoint findings are shown only if the threat names the endpoint. Use Hub’s standard badge details for threat labels and statuses. Show full findings and remediation guidance in the tab.

**Verify in the browser** — Run mapping for two architectures with their own assessments. With read access, open each report from its architecture version and verify that selecting nodes and relationships filters the same report. Check that the **Threat findings** toggle works independently of **Control evaluations**. Confirm that a missing report differs from a completed report with no applicable requirements for the selected element.

## Phase 5 — Draft a control from the compliance tab

[Architect US-04](4017-compliance-user-stories.md#us-04-ask-my-assistant-to-draft-a-missing-control)

1. Provide a draft request the architect can copy into their existing assistant. Include the threat, CALM element, framework requirement, rule-set version, scope, accepted requirement URL, and configuration or evidence guidance. Include the context needed to identify a missing framework link for an unmapped threat.
2. Direct the assistant to the existing control creation tool. The architect reviews the draft before applying it.

**Verify assistant handoff** — Copy a fixture request into an assistant and check that the draft targets the correct scope and requirement URL. Apply it to a test version and rerun mapping. Confirm that mapping and review also work with AI disabled.

## Phase 6 — Verify packaging and release readiness

1. Document installation and operator settings in the compliance extension. Include the supported catalog and rule-set versions, writer permissions, Hub-backed storage, the single active sidecar requirement, publication recovery, and the assistant workflow.
2. Install the extension in a fresh writable Hub and repeat the designer, access, and decorator checks. Measure representative reports against Hub’s 1 MiB decorator limit and verify that Hub’s decorator read permissions suit the report contents. Estimate namespace growth from saved reports and full revisions of changed or retired findings. Check the estimate against the deployment’s limits and document who can remove histories that are no longer needed.
3. Record Hub-side schema validation as a possible post-MVP change. Revisit it if Hub needs to enforce the compliance schemas for writes from any client.

**Verify release readiness** — Review the clean-install demo, storage measurements, and results from the prior checkpoints.

## CALM Hub references

- [Build and install a Hub extension](../../wt/4017-compliance-manager/docs/docs/tutorials/advanced/hub-extension.md)
- [Hub extension installation and limits](../../wt/4017-compliance-manager/docs/docs/calm-hub/index.md#extensions)
- [Extension scopes and signed identity](../../wt/4017-compliance-manager/docs/docs/calm-hub/extension-access.md)
- [Extension points and commands](../../wt/4017-compliance-manager/docs/docs/calm-hub/extension-points.md) and [Hub-rendered blocks](../../wt/4017-compliance-manager/docs/docs/calm-hub/extension-blocks.md)
- [Decorator targets, writer rules, and MCP tools](../../wt/4017-compliance-manager/docs/docs/calm-hub/mcp-and-api.md) and [built-in decorator views](../../wt/4017-compliance-manager/docs/docs/calm-hub/decorator-views.md#built-in-views)
