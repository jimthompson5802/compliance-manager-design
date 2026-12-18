# Issue #4017 gaps to address

Review of the [proposed implementation plan](4017-compliance-plan.md), [Architect stories](4017-compliance-user-stories.md), [stories for other personas](4017-compliance-user-stories-other-personas.md), and the top-level [Integration with CALM Hub](4017-proposed-design.md#integration-with-calm-hub) and [Compliance extension components](4017-proposed-design.md#compliance-extension-components) design sections. The review used the FINOS CALM skill and the local Hub references. The recommendations below are pending approval.

## Resolve before implementation

### 1. Define what a control configuration check reads

[Other personas US-10](4017-compliance-user-stories-other-personas.md#us-10-reproduce-and-explain-a-mapping-result) specifies URL and scope matching. The design and Phase 1 also evaluate declared configuration. CALM controls can declare inline `config` or reference `config-url`. If external configuration changes at the same URL, identical architecture and rule-set digests can yield different outcomes.

**Recommendation** — Evaluate inline configuration for the MVP and explicitly report external-only configuration as unevaluated. Agree on how that outcome maps to the decorator Standard. If external configuration is required at launch, retain the resolved content and digest as reproduction inputs. Make the distinction between coverage and configuration evaluation explicit in [Other personas US-10](4017-compliance-user-stories-other-personas.md#us-10-reproduce-and-explain-a-mapping-result), [Architect US-02](4017-compliance-user-stories.md#us-02-review-framework-coverage-in-the-designer), and [Other personas US-20](4017-compliance-user-stories-other-personas.md#us-20-store-control-results-for-the-diagram-and-other-tools).

**Verify** — Add fixtures for inline, missing, and external configuration. Check that coverage and evaluation outcomes remain distinguishable in the report and decorators.

[Other personas US-10](4017-compliance-user-stories-other-personas.md#us-10-reproduce-and-explain-a-mapping-result) · [Phase 1](4017-compliance-plan.md#phase-1--build-the-deterministic-mapper) · [CALM control guide](../../../.agents/skills/calm/calm-prompts/control-creation.md)

### 2. Make an exact historical report retrievable

Phase 3 retains rule-set versions and input digests. The lookup and command tasks stop at architecture version and framework release. If two rule sets evaluate the same version, `get-mapping` has no specified way to retrieve the earlier result. This also leaves the assistant's selected gap ambiguous.

**Recommendation** — Give each run an immutable report ID, define which run the designer opens by default, and let `get-mapping` and `calm-ai` retrieve an exact report by that ID.

**Verify** — Retrieve both reports after updating a rule set. Change content under the same architecture version and check that the designer marks the earlier report as stale.

[Phase 3](4017-compliance-plan.md#phase-3--save-reports-and-publish-decorators) · [Phase 5](4017-compliance-plan.md#phase-5--expose-cli-and-mcp-commands) · [Phase 6](4017-compliance-plan.md#phase-6--draft-a-control-with-calm-ai)

### 3. Define how reruns replace diagram results

Phase 3 covers retrying partial publication. It leaves open what happens when a later run changes the applicable elements, stops evaluating a control, or finds two same-key controls affecting the same element. Hub's built-in overlay chooses the newest result per element and control key. An older badge can survive if the newer run publishes nothing for that element, and overlapping keys can mask an evaluation.

**Recommendation** — Define the report's scoped control identity, the rule for combining multiple checks on one control, and how publication retires obsolete results. Use a `not-applicable` evaluation to clear an older badge where appropriate.

**Verify** — Rerun after removing an element from scope and confirm its old badge clears. Add a fixture with overlapping control keys and check the report and diagram results.

[Phase 3](4017-compliance-plan.md#phase-3--save-reports-and-publish-decorators) · [Hub overlay implementation](../wt/4017-compliance-manager/calm-hub-ui/src/visualizer/overlay/overlayEngine.ts#L111)

### 4. Specify authorization for saved reports

Phase 2 explicitly checks access to the exact architecture version for a run. Report reads are described as namespaced read routes. Saved evidence can be exposed through the designer, CLI, MCP, or assistant. Hub's signed `perm` claim describes namespace actions.

**Recommendation** — Require a shared authorization check for all report consumers, including report-ID lookups. State how the sidecar enforces any additional version visibility rules and decide how reports behave when the source version becomes archived or unavailable.

**Verify** — Test cross-namespace lookup, access revocation after a run, and a caller with write scope but without the required read access.

[Phase 2](4017-compliance-plan.md#phase-2--install-the-sidecar-and-enforce-caller-access) · [Hub extension access](../wt/4017-compliance-manager/docs/docs/calm-hub/extension-access.md#what-hub-checks)

## Tighten acceptance criteria

### 5. Pin the CALM validation contracts separately

The CALM skill calls for CALM 1.2 model validation. The existing evaluation decorator Standard extends the CALM 1.3 decorator schema. Hub also documents different rendering behavior for a passing node and a failing relationship.

**Recommendation** — Name the supported architecture schema versions in Phase 0. Validate fixtures and assistant drafts against the applicable architecture schema and emitted decorators against the exact Hub-bundled Standard.

**Verify** — Check schema validation and verify a **Met** badge on a node and a **Not met** label on a relationship.

[Decorator Standard](../wt/4017-compliance-manager/calm-hub/mongo/standards/finos.calm/control-evaluation/control-evaluation.decorator.standard.json) · [Hub control evaluation rendering](../wt/4017-compliance-manager/docs/docs/working-with-calm/calm-hub.md#control-evaluations)

### 6. Check timeout, response size, and recovery before wiring the UI and commands

The plan measures performance in Phase 7, after the run flow is established. Hub's default request timeout is 10 seconds and its default response cap is 1 MiB. The inspector action discards the reply body and refreshes extension views after success.

**Recommendation** — Measure mapping plus publication in Phase 3 and decide whether synchronous completion fits the deployment limits. If it does, test a lost response after a committed write and a retry that resumes the run. If it does not, define how callers get a run ID and check progress. Bound the `run-mapping` response as well as `get-mapping` and specify how the designer surfaces a failed or incomplete run after refresh.

**Verify** — Exercise the selected run flow at the deployment limits. Check that retry resumes the existing run, response sizes remain within limits, and the designer exposes failure or incomplete publication.

[Phases 3–5](4017-compliance-plan.md#phase-3--save-reports-and-publish-decorators) · [Hub proxy limits](../wt/4017-compliance-manager/docs/docs/calm-hub/index.md#extensions) · [Inspector action behavior](../wt/4017-compliance-manager/docs/docs/calm-hub/extension-points.md#action)

## Scope decisions for approval

### 7. Align framework selection, relationship inspection, and chat with the MVP

[Architect US-01](4017-compliance-user-stories.md#us-01-run-the-mapping-for-an-architecture-version) says “chosen supported framework version.” The plan ships a pinned release and makes the picker conditional. [Architect US-03](4017-compliance-user-stories.md#us-03-inspect-requirements-for-a-node-or-relationship) allows the designer tab as an interim view, while the plan calls for a Hub detail-panel change before release. The later “Revised compliance extension design with Hub chat” adds a Hub chat handler. The cited integration and components use the external `calm-ai` workflow.

**Recommendation** — Use a visibly labeled pinned CCC release, node and relationship inspection in the designer tab for the MVP, and the external `calm-ai` workflow for [Architect US-04](4017-compliance-user-stories.md#us-04-ask-my-assistant-to-draft-a-missing-control). Decide whether opt-in relationship support in `detail-panel` is a release requirement or a follow-up. If this baseline is approved, mark the later Hub chat design as follow-up scope and align [Architect US-01](4017-compliance-user-stories.md#us-01-run-the-mapping-for-an-architecture-version) and [Architect US-03](4017-compliance-user-stories.md#us-03-inspect-requirements-for-a-node-or-relationship) with the agreed release behavior.

[Architect US-01](4017-compliance-user-stories.md#us-01-run-the-mapping-for-an-architecture-version) · [Architect US-03](4017-compliance-user-stories.md#us-03-inspect-requirements-for-a-node-or-relationship) · [Phase 4](4017-compliance-plan.md#phase-4--wire-the-designer-workflow) · [Hub chat design](4017-proposed-design.md#revised-compliance-extension-design-with-hub-chat)

## Decision log

| Item | Status | Decision or follow-up |
|---|---|---|
| 1. Configuration inputs | Pending | |
| 2. Historical report lookup | Pending | |
| 3. Overlay behavior on rerun | Pending | |
| 4. Saved report authorization | Pending | |
| 5. CALM validation contracts | Pending | |
| 6. Run flow and Hub limits | Pending | |
| 7. MVP scope | Pending | |
