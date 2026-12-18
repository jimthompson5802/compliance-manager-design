# Proposed implementation plan for #4017

Implement US-01 through US-05 in `calm-hub-extensions/compliance` using the existing CALM Hub extension points. Store reports, threat findings, and publication progress through Hub’s decorator API. The compliance extension validates its decorator payloads for the MVP.

Use the [approved design](4017-proposed-design.md) and [architect stories](4017-compliance-user-stories.md) for the release checkpoints below. See the [other persona stories](4017-compliance-user-stories-other-personas.md) for control-evaluation publication and CLI/MCP commands, and [potential UI updates](potential-update-calm-hub-ui.md) for follow-up Hub UI work.

## Phase 0 — Agree on the MVP and fixtures

1. Obtain maintainer agreement and name an implementation owner and a rule-set reviewer and maintainer. Confirm the proposed FINOS Common Cloud Controls (CCC) catalog release, requirement subset, and first rule-set version. Review CALMGuard's framework guidance and deterministic triggers against that catalog before incorporating them.
2. Use the compliance designer tab for node and relationship inspection and the existing decorator view for threat badges. Include the Submit Payment STRIDE assessment and a version with no declared controls.
3. Prepare a writable Hub demo namespace and two versions of a sample architecture. Agree on expected results for a matched control that passes, a matched control that fails configuration, an applicable element missing a control, and an element outside the rule's scope. Include a relationship case, matched controls with missing inline evidence and external-only configuration, and a second version with no report. Use the [sample CCC rules](../ccc-rules/4017-ccc-mapping-rules.yaml) as fixture examples. Prepare authorized, read-only, and denied callers for access checks.

**Verify before implementation** — Review the agreed scope, named owners, pinned catalog and rule-set identifiers, and the expected result for each fixture element.

## Phase 1 — Build the deterministic mapper

[Other personas US-10](4017-compliance-user-stories-other-personas.md#us-10-reproduce-and-explain-a-mapping-result)

1. Define and validate the immutable rule-set file format. Include framework release, rule-set version, requirement ID and name, rule ID, applicability predicates, accepted `requirement-url` values, permitted control scopes, threat mappings, remediation guidance, and declared configuration checks. Package the reviewed initial rules.
2. Implement a pure mapper over the exact CALM document, validated STRIDE assessment, and selected framework rule set. Start with each threat and its affected CALM IDs. Evaluate requirement applicability and permitted control scopes using the rule's node type, relationship type, protocol, and metadata data-classification predicates. Match controls by accepted URL and allowed scope. Allow architecture-level controls to cover elements only where the rule permits it. Read the matched requirement entry’s inline `config` with the checks packaged in the rule set. Use `requirement-url` for matching, without fetching it, and record `config-url` without resolving it.
3. Emit a stably ordered report by threat with source assessment and revision, flow, affected IDs, unmapped threats, framework and rule-set identity, architecture and rule-set digests, matched signals, scoped control references, gaps, and configuration outcomes with findings. A requirement is **Gap** if an applicable target lacks a matching control, **Mapped** if all applicable targets have matches, and **Not applicable** if no targets apply. A matched control still counts toward coverage when a configuration check fails, lacks required inline evidence, or is unevaluated because its only configuration is external. Record those outcomes and reasons separately.

**Verify the mapper** — Run the fixtures twice with AI disabled and compare statuses, ordering, controls, evidence, and gaps. Review automated coverage for matching and missing controls, scope and URL matching, and both sides of every applicability trigger in the shipped rules. Verify passing and failing inline values, missing inline evidence, and external-only configuration. Re-run the external-only fixture after changing the content at its URL and verify identical findings and zero URL fetches by the mapper. For CALM 1.2, verify model validation rejects requirement entries with both configuration forms or neither.

## Phase 2 — Install the sidecar and enforce caller access

[Architect US-01](4017-compliance-user-stories.md#us-01-run-the-mapping-for-an-architecture-version)

1. Scaffold the sidecar and register a minimal `compliance/extension.json` with `hubApi: 0`. Install it at Hub startup using the tutorial's extension directory, backend URL, signing keys, and JWKS setup. Prove a namespaced route through the Hub proxy before wiring in the mapper.
2. Verify signed Hub assertions on every route using Hub's JWKS. Bind the assertion to the configured Hub and extension, route and scope, namespace, request method, path, query, and body. Enforce token lifetime and single use of the request ID.
3. Define a namespaced write route for runs and read routes for reports. Use `callerPermissions` where the run route also needs to check read access. Validate inputs for every caller. Check that the caller can read the requested architecture version and STRIDE assessment before using least-privilege service credentials. Use the checked namespace and require an exact version. Validate that the assessment belongs to that version before evaluation or publication.
4. Connect the run route to the mapper once authorization and exact-version retrieval work. Define consistent errors for unsupported releases, inaccessible targets, and mapping failures. Exercise the route on an authenticated Hub so the tests cover real caller permissions.

**Verify the integration boundary** — Restart Hub and confirm it discovers `compliance`. Run against an explicit fixture version via the proxy. Confirm read-only and denied callers cannot run it. Reject missing, invalid, and wrong-version assessments and verify that rejected requests produce no report or decorator. Check rejection of invalid assertions, the extension audit entry for a run, and configured request limits.

## Phase 3 — Save reports and publish threat findings

[Architect US-05](4017-compliance-user-stories.md#us-05-see-threat-findings-on-the-architecture-diagram) · [Decorator storage and validation](4017-proposed-design.md#decorator-storage-and-validation)

1. Define and validate the extension-owned schemas for reports, threat findings, and publication progress. Use a writable Hub and configure the extension’s writer. Store each completed mapping report as a `compliance-report` decorator with the canonical target for the exact version. Query Hub by namespace, type, and target, then select by assessment ID and framework release. When reading, enforce the caller’s access and use the stored assessment revision and input digests to detect stale results.
2. Register **Threat findings** as a separate decorator view with identified threats mapped to amber. Publish one derived decorator per threat, with the source assessment and threat references and that threat’s exact CALM IDs in top-level `applies-to`. Include threats with no declared controls or no framework mapping. Use distinct types for reports and publication progress so only threat findings appear in the view.
3. Persist the intended writes and their progress in a compact Hub decorator that references the report. Serialize publication per version. Use stable threat identities and reconcile writes already accepted by Hub, including when a write response was lost. When a new assessment is published, replace the previous version-wide findings. Retire resolved or removed threats and clear results for IDs a threat no longer names. Expose incomplete publication until reconciliation finishes.

**Verify persistence and recovery** — Interrupt publication after one accepted write, restart the sidecar, and retry. Verify that the saved report reopens, the retry produces no duplicate findings, and stale results clear. Open a report for another assessment and then publish it. Confirm that only publication changes the shared diagram. For Submit Payment with no declared controls, verify replay, tampering, and flooding on Mobile App → API Gateway, replay and flooding on API Gateway, and card data exposure on Payments DB.

## Phase 4 — Wire the designer workflow

[Architect US-01](4017-compliance-user-stories.md#us-01-run-the-mapping-for-an-architecture-version) · [Architect US-02](4017-compliance-user-stories.md#us-02-review-framework-coverage-in-the-designer) · [Architect US-03](4017-compliance-user-stories.md#us-03-inspect-requirements-for-a-node-or-relationship)

1. Add a resource-targeted **Run compliance mapping** form. Bind it to the version on screen and offer STRIDE assessments for that version and the supported CCC catalog release.
2. Render the **Compliance** tab using Hub blocks. Show the selected assessment, flow, framework release, published assessment, and coverage by threat. Show missing framework mappings, gaps, mapped and inapplicable requirements, and configuration outcomes. Present distinct states for a missing report, a failed run, incomplete publication, stale results, and a completed run with zero gaps.
3. Use the existing designer-tab selection context to show requirements, controls, threats, and guidance for the selected node or relationship. Match the exact CALM ID so endpoint findings are shown only if the threat names the endpoint. Use Hub’s standard badge details for threat labels and statuses. Show full findings and remediation guidance in the tab.

**Verify in the browser** — Run from the designer, reopen a report, switch assessments, and select different nodes and relationships. Check that the **Threat findings** toggle works independently of **Control evaluations**. Confirm that a missing report differs from a completed report with no applicable requirements for the selected element.

## Phase 5 — Draft a control from the compliance tab

[Architect US-04](4017-compliance-user-stories.md#us-04-ask-my-assistant-to-draft-a-missing-control)

1. Provide a draft request the architect can copy into their existing assistant. Include the threat, CALM element, framework requirement, rule-set version, scope, accepted requirement URL, and configuration or evidence guidance. Include the context needed to identify a missing framework link for an unmapped threat.
2. Direct the assistant to the existing control creation tool. The architect reviews the draft before applying it.

**Verify assistant handoff** — Copy a fixture request into an assistant and check that the draft targets the correct scope and requirement URL. Apply it to a test version and rerun mapping. Confirm that mapping and review also work with AI disabled.

## Phase 6 — Verify packaging and release readiness

1. Document installation and operator settings in the compliance extension. Include the supported catalog and rule-set versions, writer permissions, Hub-backed storage, publication recovery, and the assistant workflow.
2. Install the extension in a fresh writable Hub and repeat the designer, access, and decorator checks. Measure representative report sizes against Hub’s 1 MiB decorator limit and verify that Hub’s decorator read permissions suit the stored report contents. Review storage growth against the deployment’s namespace limits.
3. Record Hub-side schema validation as a possible post-MVP change. Revisit it if Hub needs to enforce the compliance schemas for writes from any client.

**Verify release readiness** — Review the clean-install demo, storage measurements, and results from the prior checkpoints.

## CALM Hub references

- [Build and install a Hub extension](../../wt/4017-compliance-manager/docs/docs/tutorials/advanced/hub-extension.md)
- [Hub extension installation and limits](../../wt/4017-compliance-manager/docs/docs/calm-hub/index.md#extensions)
- [Extension scopes and signed identity](../../wt/4017-compliance-manager/docs/docs/calm-hub/extension-access.md)
- [Extension points and commands](../../wt/4017-compliance-manager/docs/docs/calm-hub/extension-points.md) and [Hub-rendered blocks](../../wt/4017-compliance-manager/docs/docs/calm-hub/extension-blocks.md)
- [Decorator targets, writer rules, and MCP tools](../../wt/4017-compliance-manager/docs/docs/calm-hub/mcp-and-api.md) and [built-in decorator views](../../wt/4017-compliance-manager/docs/docs/calm-hub/decorator-views.md#built-in-views)
