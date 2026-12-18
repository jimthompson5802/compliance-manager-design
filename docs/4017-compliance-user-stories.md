# CALM Hub compliance user stories

These draft stories carry CALMGuard’s control mapping, gap review, and remediation workflow into CALM Hub and `calm-ai`. Every compliance analysis starts with a valid STRIDE threat-model assessment for the architecture version under review. The threats and their affected elements determine which framework requirements to assess and where to check for controls. Reviewers can trace the results back to the threat and see it on the affected nodes and relationships. The architect selects the control framework for each run. FINOS Common Cloud Controls (CCC) is the only supported framework in the first release. Adding a framework such as PCI DSS or SOX gives the architect another choice for analyzing the same assessment. Rule-set ownership and a general overlay for unmapped requirements are open decisions. The proposal requires maintainer agreement and an owner before implementation. [Issue #4017](https://github.com/finos/architecture-as-code/issues/4017)

## 1. Run the mapping for an architecture version

As an architect, I want to run compliance analysis from a threat-model assessment for the architecture version I am reviewing, so that I can check the controls that address the assessed threats before a design review.

- To run the compliance action, I select a STRIDE assessment for the architecture version on screen and a control framework. The designer shows CCC as the only available choice in the first release and identifies the CCC catalog release used for the run. I can reopen the saved results for that version, assessment, and framework.
- The selected framework determines which requirements and controls the analysis considers for the threats in the assessment. When another framework is supported, I can select it and rerun the same assessment to see the controls it calls for.
- If the assessment is missing, invalid, or for a different architecture version, Hub explains the problem and rejects the run before evaluating controls or publishing results.
- The action runs with my CALM Hub permissions. Hub rejects a request without the required access, writes no results for it, and applies its extension audit and request limits.
- If the mapping fails, the designer shows an error and distinguishes the failure from a completed run with no gaps.

[CALMGuard Analyze button](../calm-guard/src/components/dashboard/analyze-button.tsx)

## 2. Reproduce and explain a mapping result

As a compliance reviewer, I want to trace each result to a versioned rule, so that I can reproduce it and verify why a requirement applies.

- The extension starts with each threat and the elements it names. Versioned threat-to-requirement mappings for the selected framework release select candidate requirements for those elements. Each supported framework release has its own mappings and rules. Each result identifies the threat, affected element, framework release, rule-set version, requirement, rule, matched architecture signals, and any matching CALM controls.
- Rules check candidate requirements for applicability using signals such as node type, relationship type, protocol, and data classification. A threat with no configured requirement mapping for the selected framework stays visible as an unmapped threat. For an applicable requirement, the mapping links controls with a recognized `requirement-url` at the relevant architecture, node, or relationship scope. If no control matches, the result records a gap. A requirement whose applicability conditions fail is reported as not applicable.
- For a matched requirement entry, the mapper checks inline `config` using the pinned rules. It uses `requirement-url` as a match key and records an external `config-url` as unevaluated without fetching it. The saved report identifies the exact architecture version, assessment revision, framework release, and mapping and rule-set versions. The same inputs yield the same results with AI disabled.
- Tests cover a matching control, an applicable element with no matching control, passing and failing inline values, missing inline evidence, external-only configuration, and both sides of each applicability trigger in the shipped rule sets.

[CALMGuard compliance mapper](../calm-guard/src/lib/agents/compliance-mapper.ts) · [CALMGuard deterministic pre-check](../calm-guard/src/lib/learning/pre-check.ts)

## 3. Review framework coverage in the designer

As an architect, I want to review coverage by threat for the architecture version on screen, so that I can see which threats need controls and which still need a requirement mapping.

- The compliance `designer-tab` shows the assessment, flow, and framework release. For each threat, it lists the affected elements, linked requirements with IDs and names, and any CALM controls that address those requirements.
- An applicable requirement with no matching control appears as a gap. The tab distinguishes gaps, mapped requirements, and requirements that do not apply. It shows configuration results separately from coverage, including failed checks, insufficient evidence, and unevaluated external configuration.
- The designer opens the saved report for the selected architecture version, assessment, and framework. If that combination has no report, it prompts me to run the analysis. When several frameworks are supported, I can open each framework’s results for the same assessment.

[CALMGuard control matrix](../calm-guard/src/components/dashboard/control-matrix.tsx)

## 4. Inspect requirements for a node or relationship

As an architect, I want to see the requirements and gaps for a selected node or relationship, so that I know where a missing control belongs.

- Selecting a node or relationship shows the requirements that apply to that element, the controls that address them, and any gaps for that element. Selecting a different element updates the results.
- The selected element shows the threats that name it and the related control findings. A threat on a relationship appears on an endpoint only if the threat also names that node.
- When an element has no applicable requirements in a completed mapping, the panel says so. If the version has no mapping, the panel shows that it has yet to be evaluated.

The proposed `detail-panel` needs relationship selection support in Hub. The current panel passes node selections only. The `designer-tab` already receives either element type and can show relationship results if the MVP needs an interim view. [CALMGuard architecture graph](../calm-guard/src/components/graph/architecture-graph.tsx) · [Hub extension points](../docs/docs/calm-hub/extension-points.md)

## 5. Store control results for the diagram and other tools

As a platform engineer, I want control evaluations saved with the architecture version, so that reviewers can see them on the diagram and other tools can retrieve them.

- A successful run writes a `control-evaluation` decorator for each control matched through the threat-driven mapping with an applicable configuration check. Use `met` for passing checks and `not-met` with a finding for failed checks, insufficient evidence, or a check that could not run because the configuration is external. Keep the precise reason in the saved report. Each decorator passes the existing Standard, targets the evaluated version, identifies the control, and names the nodes or relationships it applies to where relevant.
- After reopening that version, an authorized reader can retrieve the saved decorators. The built-in overlay draws the applicable control results on their diagram elements.
- Hub reserves `control-evaluation` for the configured extension writer and rejects writes for that type from other principals. Requirements with no matching control appear in the mapping views without a control evaluation decorator.

[CALMGuard control results](../calm-guard/src/lib/agents/compliance-mapper.ts) · [Hub control evaluations](../docs/docs/working-with-calm/calm-hub.md#control-evaluations) · [Hub decorator writer settings](../docs/docs/calm-hub/mcp-and-api.md)

## 6. Run the same mapping through CLI and MCP

As a CI engineer, I want to run the Hub mapping through CLI or MCP, so that an existing review job can consume the results.

- Each published compliance command is available through `calm hub ext compliance <command>` and has a corresponding Hub MCP tool.
- An authorized caller supplies an explicit architecture version, its STRIDE assessment, and a supported control framework release. CCC is the only framework accepted in the first release. The same inputs and rule-set version produce the same threat findings, requirements, control references, and gaps as the designer.
- Both interfaces reject a missing or invalid assessment, a version mismatch, an unsupported framework release, or a request the caller cannot access.

[Issue #4017 extension commands](https://github.com/finos/architecture-as-code/issues/4017) · [Hub extension points](../docs/docs/calm-hub/extension-points.md)

## 7. Ask my assistant to draft a missing control

As an architect, I want to use my existing AI assistant to propose a CALM control for a gap, so that I can review it before changing the architecture.

- Given a mapping result, the `calm-ai` compliance tool guides my assistant to the requirement, rule-set version, and affected architecture, node, or relationship for the selected gap.
- The assistant uses the existing control creation tool to draft a CALM control for the appropriate scope, with a `requirement-url` that the mapping rule recognizes. The proposal explains which gap it addresses and leaves application of the change to the user.
- When I start from a threat finding with a mapped gap, the proposal identifies the threat and the requirement it addresses. If the threat has no framework mapping, the assistant identifies the missing link for review.
- I can run the mapping and review its results with AI disabled. I use my own assistant when I want a proposal.

[CALMGuard remediator](../calm-guard/src/lib/agents/calm-remediator.ts) · [CALM control creation tool](../calm-ai/tools/control-creation.md)

## 8. Review a threat model against the framework

As a security reviewer, I want the analysis to start from the recorded threats and affected elements, so that I can see which controls address each threat in the assessed flow.

- Before mapping, the extension validates the assessment decorator against the STRIDE standard and checks that the flow and affected element IDs resolve in the selected architecture version. The report identifies the assessment and flow and lists each threat with its affected elements, classification, and status.
- For each configured threat-to-requirement mapping, the report shows the requirement, affected element, matching control, and configuration result. It distinguishes a missing control, a failed or unevaluated configuration check, and a threat with no configured mapping for the selected framework. A threat stays visible when there is no applicable control evidence.

[Submit Payment STRIDE sample](../../wt/4017-compliance-manager/calm-hub-extensions/compliance/fixtures/threat-model/submit-payment-no-controls.stride.threat-model.decorator.json)

## 9. See threat findings on the architecture diagram

As an architect, I want to see threat badges on affected nodes and relationships, so that I can find where a threat applies while reviewing the architecture.

- The Diagram legend has a **Threat findings** overlay that I can turn on or off independently of **Control evaluations**. An identified threat adds an amber badge to each node or relationship named by that threat. Opening a badge lists the findings for that element. Badge colour reflects the threat status mapping, and the report shows control evaluation outcomes separately.
- For the Submit Payment sample, the **Mobile App → API Gateway** relationship shows access token replay, payment tampering in transit, and payment endpoint flooding. The **API Gateway** node shows replay and flooding. The **Payments DB** node shows card data exposure from storage. These findings appear even when the architecture declares no controls.
- Findings appear on the evaluated architecture version when I reopen it. A retry does not duplicate findings. After a successful reassessment, resolved or removed threats clear their previous badges where no other active findings remain. The report indicates when publication is incomplete.

The extension manifest defines the overlay. The analysis publishes one derived decorator per threat to the evaluated version. It copies that threat’s own affected element IDs into the record’s top-level `applies-to`, so Hub can show each finding on the right node or relationship. The STRIDE assessment remains the source of the threat details.

[Hub decorator views](https://calm.finos.org/calm-hub/calm-hub-decorator-views/)

## Release checks

- Verify that Hub loads the extension manifest. Include the extension in `build-calm-hub-extensions.yml`.
- Verify that the designer offers CCC as its sole framework and displays the catalog release used in the saved report. Verify that CLI and MCP accept CCC and reject unsupported frameworks.
- Verify that the designer, CLI, and MCP reject missing, invalid, and wrong-version assessments without publishing results. Verify that a valid assessment with an unmapped threat shows it for review.
- Verify the Submit Payment sample in Hub with the threat overlay enabled. Check badge details on a node and a relationship, version isolation, retry without duplicates, and badge removal after reassessment.
- Publish the supported frameworks, rule-set versions, threat-model inputs, and overlay settings in the extension docs. List the extension in the extensions README and document the `calm-ai` tool.
- Review CALMGuard’s framework skill material before using it in a rule set. Assess mapping performance before release.

[Issue #4017 testing and documentation requirements](https://github.com/finos/architecture-as-code/issues/4017)

## How CALMGuard analyzes FINOS CCC today

Selecting **FINOS-CCC** limits the learned-rule pre-check to CCC when it is the only framework selected. The AI Compliance Mapper still receives guidance for all five frameworks on every run. [Pre-check](../calm-guard/src/lib/learning/pre-check.ts) · [Compliance Mapper](../calm-guard/src/lib/agents/compliance-mapper.ts)

1. **Load a CALM architecture and click Analyze.** Select **FINOS-CCC** and clear the other framework checkboxes to run only the CCC pre-checks. The browser sends the CALM document, `frameworks: ["CCC"]`, and any learned rules and context to `POST /api/analyze`. [Framework selector](../calm-guard/src/components/calm/architecture-selector.tsx) · [Analyze request](../calm-guard/src/hooks/use-agent-stream.ts)
2. **Validate and prepare the architecture.** The API rejects invalid CALM input. For valid input, it passes the nodes, relationships, controls, and flows to the analysis pipeline, along with a summary of element types and protocols. [Analyze API](../calm-guard/src/app/api/analyze/route.ts) · [Input extraction](../calm-guard/src/lib/calm/extractor.ts)
3. **Run any learned CCC rules.** The pre-check tests rules tagged `CCC` for triggers such as a database node, an HTTP connection, or a missing control. It reports matches as advisory findings. The analysis continues to the AI agents even if there are no learned CCC rules. [Pre-check](../calm-guard/src/lib/learning/pre-check.ts) · [Orchestrator](../calm-guard/src/lib/agents/orchestrator.ts)
4. **Map the architecture to CCC requirements.** The Compliance Mapper sends the architecture and framework guidance to the LLM. For example, the CCC guidance treats a database’s `data-encryption` control as evidence for encryption at rest. The mapper can link the requirement to that control or flag a gap when the architecture lacks evidence. It returns statuses, evidence, recommendations, gaps, and a framework score. The Architecture Analyzer, Pipeline Generator, and Cloud Infrastructure Generator run in parallel. [CCC guidance](../calm-guard/skills/FINOS-CCC.md) · [Compliance Mapper](../calm-guard/src/lib/agents/compliance-mapper.ts) · [Orchestrator](../calm-guard/src/lib/agents/orchestrator.ts)
5. **Review the CCC results.** When architecture analysis and compliance mapping succeed, the Risk Scorer produces an overall score for the full analysis, framework scores, and prioritized findings. Open **Compliance → Control Matrix** and filter by `CCC` to see the CCC mapping rows. The browser also records patterns from the run for future pre-checks. [Risk Scorer](../calm-guard/src/lib/agents/risk-scorer.ts) · [Control Matrix](../calm-guard/src/components/dashboard/control-matrix.tsx) · [Post-analysis learning](../calm-guard/src/hooks/use-agent-stream.ts)

## How the CALMGuard Compliance Mapper works

`mapCompliance()` sends the parsed CALM architecture and five framework guides to an LLM. The model decides which requirements apply, which CALM controls address them, and where the architecture has gaps. [Compliance Mapper](../calm-guard/src/lib/agents/compliance-mapper.ts)

1. **Build the prompt.** The mapper loads its role, model, and skill files from `agents/compliance-mapper.yaml`. It uses Gemini 2.5 Flash by default and falls back to the app’s default model if it cannot resolve the configured model. The prompt includes nodes, relationships, controls, flows, computed metadata, the framework guides, and any learning context from previous runs. The YAML declares a temperature and token limit, but the `generateObject()` call passes neither setting. [Agent configuration](../calm-guard/agents/compliance-mapper.yaml) · [Compliance Mapper](../calm-guard/src/lib/agents/compliance-mapper.ts)
2. **Map requirements to controls.** The prompt asks the model to inspect controls at the architecture, node, and relationship levels and consider signals such as node types and protocols. In CALMGuard’s CCC guide, a database’s `data-encryption` control counts as evidence for `CCC-DPP-01`, encryption at rest. The model assigns `compliant`, `partial`, `non-compliant`, or `not-applicable`. Each mapping row includes the framework requirement ID, a CALM control ID or `null`, evidence, a recommendation, and a severity. [CCC guidance](../calm-guard/skills/FINOS-CCC.md) · [Mapping schema](../calm-guard/src/lib/agents/compliance-mapper.ts)
3. **Validate the structured response.** The model returns mapping rows, framework scores and counts, a gap list, and a summary. The prompt gives it the scoring formula `(compliant + 0.5 × partial) / total × 100`. Zod checks the response structure, allowed statuses, and score ranges. The schema treats control IDs and evidence as strings, and the mapper uses scores as returned by the model. If the call fails, the mapper retries twice, after one and two seconds, and adds the previous error to the retry prompt. [Schema, scoring prompt, and retry logic](../calm-guard/src/lib/agents/compliance-mapper.ts)
4. **Stream findings and return the result.** The mapper emits a dashboard finding for each `partial` or `non-compliant` row and returns the full result to the orchestrator. The Control Matrix displays the mapping rows, and the Risk Scorer uses the result alongside the architecture analysis. If the mapper exhausts its retries, the orchestrator records the failure and skips risk scoring. [Compliance Mapper](../calm-guard/src/lib/agents/compliance-mapper.ts) · [Control Matrix](../calm-guard/src/components/dashboard/control-matrix.tsx) · [Orchestrator](../calm-guard/src/lib/agents/orchestrator.ts)

The selected framework filters the deterministic pre-check. The orchestrator reports its matches as advisory events and passes the existing learning context to the mapper. The mapper’s prompt requests all five frameworks, so the CCC mapping depends on how the model interprets the CALM document and the guidance in `FINOS-CCC.md`. [Orchestrator](../calm-guard/src/lib/agents/orchestrator.ts) · [Mapper prompt](../calm-guard/src/lib/agents/compliance-mapper.ts)

## How the CALMGuard Risk Scorer works

The Risk Scorer is the final AI agent in the Analyze flow. The model supplies the overall score, framework scores, node risk levels, prioritized findings, and summaries. [Risk Scorer](../calm-guard/src/lib/agents/risk-scorer.ts)

1. **Gather the inputs.** After the parallel agents finish, the orchestrator runs the Risk Scorer if both the Architecture Analyzer and Compliance Mapper succeed. It sends their results, the proposed pipeline configuration, and the parsed CALM architecture. If pipeline generation fails, a placeholder tells the scorer that pipeline data is unavailable. The cloud infrastructure result stays in the overall analysis result. [Orchestrator](../calm-guard/src/lib/agents/orchestrator.ts)
2. **Estimate the overall score and assign a rating.** The prompt asks the model to start at 100 and subtract weighted penalties. It assigns 40% to compliance scores, 30% to architecture finding severity, 20% to pipeline security maturity, and 10% to trust boundary violations. The model decides the numeric penalties. The prompt maps the score to Low (80–100), Medium (60–79), High (40–59), or Critical (0–39). The CALMGuard framework docs describe a different severity-deduction formula. The runtime uses the weights above. [Scoring prompt](../calm-guard/src/lib/agents/risk-scorer.ts) · [Documented formula](../calm-guard/docs/docs/compliance/frameworks.md#scoring-algorithm)
3. **Produce framework scores, node risks, and findings.** The prompt asks the model to carry over scores for SOX, PCI DSS, FINOS CCC, and NIST CSF from the Compliance Mapper and apply the same rating bands. A CCC score of 72 should appear as 72, Medium. The scorer ignores the framework selector, so selecting CCC still gives an overall score for the full analysis. SOC 2 can appear in the mapping, and the Risk Scorer’s framework score schema lists four frameworks. For each node, the model assigns a risk level, contributing factors, and a gap count. The dashboard repeats the same status for that node across framework columns. The prompt also asks for ten prioritized findings with recommendations, a technical summary, and an executive summary. [Risk Scorer](../calm-guard/src/lib/agents/risk-scorer.ts) · [Risk Heat Map](../calm-guard/src/components/dashboard/risk-heat-map.tsx)
4. **Validate and publish the result.** The scorer uses Gemini 2.5 Flash by default and requests structured output through `generateObject()`. Zod checks the shape, score ranges, rating values, and nonnegative integer gap counts. Scores and ratings are checked independently, and the findings array has no ten-item limit. The scorer retries a failed call after one second and again after two seconds. On success, it streams critical and high findings to the activity feed and returns the full assessment to the dashboard. [Agent configuration](../calm-guard/agents/risk-scorer.yaml) · [Validation, retries, and events](../calm-guard/src/lib/agents/risk-scorer.ts)
