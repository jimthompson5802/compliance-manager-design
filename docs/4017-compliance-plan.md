# Proposed implementation plan for #4017

Build `calm-hub-extensions/compliance` as a stateful HTTP sidecar for one CALM Hub. The designer, CLI, and MCP share a deterministic mapper and durable reports. Hub stores and displays control evaluations through its existing decorator API and overlay. [Architect US-04](4017-compliance-user-stories.md#us-04-ask-my-assistant-to-draft-a-missing-control) uses the user's assistant through `calm-ai`.

This plan uses the top-level [Integration with CALM Hub](4017-proposed-design.md#integration-with-calm-hub) and [Compliance extension components](4017-proposed-design.md#compliance-extension-components) sections and covers the original seven user stories across the [Architect stories](4017-compliance-user-stories.md) and [stories for other personas](4017-compliance-user-stories-other-personas.md). Execute the phases in order and use each checkpoint to review the working increment before continuing.

## Phase 0 — Agree on the MVP and fixtures

1. Obtain maintainer agreement and name an implementation owner and a rule-set reviewer and maintainer. Confirm the proposed FINOS Common Cloud Controls (CCC) catalog release, requirement subset, and first rule-set version. Review CALMGuard's framework guidance and deterministic triggers against that catalog before incorporating them.
2. Confirm the release scope for element inspection. Plan to demonstrate node and relationship inspection in the designer tab and ship opt-in relationship support for the detail panel. Record the decision on a separate gap overlay. The baseline uses the built-in control evaluation overlay and shows gaps in the report views.
3. Prepare a writable Hub demo namespace and two versions of a sample architecture. Agree on expected results for a matched control that passes, a matched control that fails configuration, an applicable element missing a control, and an element outside the rule's scope. Include a relationship case, matched controls with missing inline evidence and external-only configuration, and a second version with no report. Use the [sample CCC rules](4017-ccc-mapping-rules.yaml) as fixture examples. Prepare authorized, read-only, and denied callers for access checks.

**Verify before implementation** — Review the agreed scope, named owners, pinned catalog and rule-set identifiers, and the expected result for each fixture element.

## Phase 1 — Build the deterministic mapper

[Other personas US-10](4017-compliance-user-stories-other-personas.md#us-10-reproduce-and-explain-a-mapping-result)

1. Define and validate the immutable rule-set file format. Include framework release, rule-set version, requirement ID and name, rule ID, applicability predicates, accepted `requirement-url` values, permitted control scopes, and declared configuration checks. Package the reviewed initial rules.
2. Implement a pure mapper over the exact CALM document and selected rule set. Evaluate applicability at architecture, node, and relationship scope using the rule's node type, relationship type, protocol, and metadata data-classification predicates. Match controls by accepted URL and allowed scope. Allow architecture-level controls to cover elements only where the rule permits it. Read the matched requirement entry’s inline `config` with the checks packaged in the rule set. Use `requirement-url` for matching, without fetching it, and record `config-url` without resolving it.
3. Emit a stably ordered report with framework and rule-set identity, architecture and rule-set digests, matched signals, scoped control references, gaps, and configuration outcomes with findings. A requirement is **Gap** if an applicable target lacks a matching control, **Mapped** if all applicable targets have matches, and **Not applicable** if no targets apply. A matched control still counts toward coverage when a configuration check fails, lacks required inline evidence, or is unevaluated because its only configuration is external. Record those outcomes and reasons separately.

**Verify the mapper** — Run the fixtures twice with AI disabled and compare statuses, ordering, controls, evidence, and gaps. Review automated coverage for matching and missing controls, scope and URL matching, and both sides of every applicability trigger in the shipped rules. Verify passing and failing inline values, missing inline evidence, and external-only configuration. Re-run the external-only fixture after changing the content at its URL and verify identical findings and zero URL fetches by the mapper. For CALM 1.2, verify model validation rejects requirement entries with both configuration forms or neither.

## Phase 2 — Install the sidecar and enforce caller access

[Architect US-01](4017-compliance-user-stories.md#us-01-run-the-mapping-for-an-architecture-version)

1. Scaffold the sidecar and register a minimal `compliance/extension.json` with `hubApi: 0`. Install it at Hub startup using the tutorial's extension directory, backend URL, signing keys, and JWKS setup. Prove a namespaced route through the Hub proxy before wiring in the mapper.
2. Verify signed Hub assertions on every route using Hub's JWKS. Bind the assertion to the configured Hub and extension, route and scope, namespace, request method, path, query, and body. Enforce token lifetime and single use of the request ID.
3. Define a namespaced write route for runs and read routes for reports. Use `callerPermissions` where the run route also needs to check read access. Validate inputs at the sidecar for every caller, including CLI. Check that the caller can read the requested architecture version before fetching it with least-privilege service credentials. Use the checked path namespace and require an explicit version. Keep command routes free of `hubData`.
4. Connect the run route to the mapper once authorization and exact-version retrieval work. Define consistent errors for unsupported releases, inaccessible targets, and mapping failures. Exercise the route on an authenticated Hub so the tests cover real caller permissions.

**Verify the integration boundary** — Restart Hub and confirm it discovers `compliance`. Run against an explicit fixture version via the proxy. Confirm read-only and denied callers cannot run it and that rejected requests produce no report or decorator. Check rejection of invalid assertions, the extension audit entry for a run, and configured request limits.

## Phase 3 — Save reports and publish decorators

[Other personas US-20](4017-compliance-user-stories-other-personas.md#us-20-store-control-results-for-the-diagram-and-other-tools)

1. Persist mapping reports, reproduction inputs and digests, and publication progress in durable sidecar storage. Key lookups by namespace, architecture ID, exact version, and framework release, retaining the rule-set version and input digest for reproducibility. Detect a stale report when the stored digest differs from the current content for that version.
2. Configure Hub to reserve `control-evaluation` for the designated writer principal with `calm.decorators.reserved."control-evaluation".writers`. Convert each matched control with an applicable configuration check into a decorator that validates against the existing Standard. Publish `met` for passing checks and `not-met` with a finding for failed checks, insufficient evidence, or external-only configuration. For external-only configuration, explain that the check could not run because the configuration was external. Use Hub's canonical version target, identify the control and requirement URL, include applicable node or relationship IDs where relevant, and include findings for failed checks. Keep unmatched requirements in the report.
3. Serialize publication for each architecture version. Persist the intended writes before publishing, record each accepted decorator, and reconcile current Hub records on retry, including when a response was lost after Hub committed the write. Account for Hub's append-only updates for reserved types. Mark the run complete once all planned writes succeed and expose incomplete publication so users can retry the same run.

**Verify persistence and recovery** — Interrupt publication after one accepted write, restart the sidecar, and retry. Confirm it resumes without duplicate current decorators. Reopen the architecture version, retrieve the decorators as an authorized reader, and confirm the built-in overlay shows pass and fail badges on the expected elements. Verify the Standard accepts the stored decorators, the external-only case retains its unevaluated reason in the report and its finding in Hub, and Hub rejects writes from another principal.

## Phase 4 — Wire the designer workflow

[Architect US-01](4017-compliance-user-stories.md#us-01-run-the-mapping-for-an-architecture-version) · [Architect US-02](4017-compliance-user-stories.md#us-02-review-framework-coverage-in-the-designer) · [Architect US-03](4017-compliance-user-stories.md#us-03-inspect-requirements-for-a-node-or-relationship)

1. Add a **Run compliance mapping** inspector action for the pinned release. Submit the exact version on screen to the shared run route. Use Hub's action status and successful-write refresh. If framework selection enters the agreed scope, add a resource-targeted form on its own route and call the same service.
2. Render the **Compliance** designer tab using Hub blocks. Show the framework release and rule-set version, coverage counts, and a filterable requirement table with ID, name, status, and matching controls. Display configuration outcomes beside coverage, including insufficient evidence and unevaluated external configuration. Show the correct state for no run, failure, incomplete publication, stale results, and a completed report with zero gaps. Make incomplete publication visible on reopening or refreshing the report, since Hub refreshes the inspector automatically only after successful writes.
3. Use the tab's existing selection context for the demo. Look up the selected node or relationship in the saved report and show applicable requirements, controls, and gaps. Distinguish an unevaluated version from a completed mapping with no applicable requirements for the element.
4. For release, add opt-in relationship support to Hub's `detail-panel` manifest and inspector with tests for existing node-only behavior. Register the compliance detail panel after that support lands and reuse the tab's element lookup.

**Verify in the browser** — Run the sample from the designer, check the coverage table and badges, select different nodes and relationships, and switch to the unevaluated version. Reopen the evaluated version to see its saved report. Exercise a failed run and a successful run with zero gaps and confirm the UI distinguishes them.

## Phase 5 — Expose CLI and MCP commands

[Other personas US-30](4017-compliance-user-stories-other-personas.md#us-30-run-the-same-mapping-through-cli-and-mcp)

1. Publish `run-mapping` and `get-mapping` in the manifest with Hub-compatible input and output schemas. Bind commands to the same run and report logic used by the designer. Require explicit architecture, version, and framework release. Return structured report data and page reads if needed to stay within Hub's response limit.
2. Check discovery and dispatch through `calm hub ext compliance <command>` and `ext_compliance_run-mapping` and `ext_compliance_get-mapping` with MCP enabled. Confirm both interfaces return clear errors for unsupported releases and inaccessible architecture versions.

**Verify cross-interface parity** — Run from the designer and retrieve that saved result from CLI and MCP. Run the same inputs through each command surface and compare requirement statuses, control references, and gaps for the same rule-set version.

## Phase 6 — Draft a control with calm-ai

[Architect US-04](4017-compliance-user-stories.md#us-04-ask-my-assistant-to-draft-a-missing-control)

1. Add a `calm-ai` prompt that reads a selected gap through the Hub MCP report tool and supplies the requirement, rule-set version, affected architecture or element, and an accepted requirement URL.
2. Reuse the existing control-creation tool to draft and validate a control at the correct scope. Explain which gap it addresses and leave application of the change to the user.

**Verify assistant handoff** — Ask the assistant to draft a control for a fixture gap. Inspect the scope and URL and confirm the architecture has not changed. Apply the draft to a test version and rerun mapping to confirm that the control is recognized. Repeat the mapping and review workflow with AI disabled.

## Phase 7 — Verify packaging, documentation, and performance

1. Include the extension in `build-calm-hub-extensions.yml` and list it in the extensions README. Document installation, supported frameworks and rule-set versions, auth and writer settings, durable storage, retry behavior, command usage, and the `calm-ai` prompt.
2. Install the built artifact in a fresh writable Hub and repeat the manifest, designer, decorator, CLI, and MCP smoke checks. Measure mapping and end-to-end publication time, response size, and concurrent calls on representative architectures against the deployment's Hub limits. Resolve overruns and repeat the measurements before release.

**Verify release readiness** — Review the CI build, clean-install demo, performance measurements, and the results of the prior checkpoints.

## CALM Hub references

- [Build and install a Hub extension](../wt/4017-compliance-manager/docs/docs/tutorials/advanced/hub-extension.md)
- [Hub extension installation and limits](../wt/4017-compliance-manager/docs/docs/calm-hub/index.md#extensions)
- [Extension scopes and signed identity](../wt/4017-compliance-manager/docs/docs/calm-hub/extension-access.md)
- [Extension points and commands](../wt/4017-compliance-manager/docs/docs/calm-hub/extension-points.md) and [Hub-rendered blocks](../wt/4017-compliance-manager/docs/docs/calm-hub/extension-blocks.md)
- [Decorator targets, writer rules, and MCP tools](../wt/4017-compliance-manager/docs/docs/calm-hub/mcp-and-api.md) and [built-in decorator views](../wt/4017-compliance-manager/docs/docs/calm-hub/decorator-views.md#built-in-views)
