# CALM Hub compliance user stories

These draft stories carry CALMGuard’s control mapping, gap review, and remediation workflow into CALM Hub and `calm-ai`. FINOS Common Cloud Controls (CCC) is the suggested MVP framework from the issue discussion. The first release’s framework selection, rule-set ownership, and whether to add a diagram overlay for gaps are open decisions. The proposal requires maintainer agreement and an owner before implementation. [Issue #4017](https://github.com/finos/architecture-as-code/issues/4017)

## 1. Run the mapping for an architecture version

As an architect, I want to run a framework mapping from the architecture version I am reviewing, so that I can check its controls before a design review.

- When I run the compliance action in the designer, the extension evaluates the architecture version on screen against the chosen supported framework version. I can open the result for that architecture version.
- The action runs with my CALM Hub permissions. Hub rejects a request without the required access, writes no results for it, and applies its extension audit and request limits.
- If the mapping fails, the designer shows an error and distinguishes the failure from a completed run with no gaps.

[CALMGuard Analyze button](../calm-guard/src/components/dashboard/analyze-button.tsx)

## 2. Reproduce and explain a mapping result

As a compliance reviewer, I want to trace each result to a versioned rule, so that I can reproduce it and verify why a requirement applies.

- For each supported framework version, the extension loads a versioned rule-set file. The mapping identifies the framework version, rule-set version, requirement, rule, matched architecture signals, and any matching CALM controls.
- A rule can use node type, relationship type, protocol, and data classification in metadata to determine applicability. For an applicable requirement, the mapping links controls with a recognized `requirement-url` at the relevant architecture, node, or relationship scope. If no control matches, the result records a gap. A requirement whose applicability conditions fail is reported as not applicable.
- For a matched requirement entry, the mapper checks inline `config` using the pinned rules. It uses `requirement-url` as a match key and records an external `config-url` as unevaluated without fetching it. The same architecture and rule set yield the same coverage, matches, gaps, and configuration findings. Mapping runs with no LLM configured.
- Tests cover a matching control, an applicable element with no matching control, passing and failing inline values, missing inline evidence, external-only configuration, and both sides of each applicability trigger in the shipped rule sets.

[CALMGuard compliance mapper](../calm-guard/src/lib/agents/compliance-mapper.ts) · [CALMGuard deterministic pre-check](../calm-guard/src/lib/learning/pre-check.ts)

## 3. Review framework coverage in the designer

As an architect, I want a framework view for the architecture version on screen, so that I can find requirements that need a control.

- The compliance `designer-tab` shows the framework and version. It lists each requirement in the selected rule set with its ID, name, mapping status, and any CALM controls that address it.
- An applicable requirement with no matching control appears as a gap. The tab distinguishes gaps, mapped requirements, and requirements that do not apply. It shows configuration results separately from coverage, including failed checks, insufficient evidence, and unevaluated external configuration.
- Switching architecture versions shows the results for the new version. If it has no mapping, the tab prompts me to run one.

[CALMGuard control matrix](../calm-guard/src/components/dashboard/control-matrix.tsx)

## 4. Inspect requirements for a node or relationship

As an architect, I want to see the requirements and gaps for a selected node or relationship, so that I know where a missing control belongs.

- Selecting a node or relationship shows the requirements that apply to that element, the controls that address them, and any gaps for that element. Selecting a different element updates the results.
- When an element has no applicable requirements in a completed mapping, the panel says so. If the version has no mapping, the panel shows that it has yet to be evaluated.

The proposed `detail-panel` needs relationship selection support in Hub. The current panel passes node selections only. The `designer-tab` already receives either element type and can show relationship results if the MVP needs an interim view. [CALMGuard architecture graph](../calm-guard/src/components/graph/architecture-graph.tsx) · [Hub extension points](../docs/docs/calm-hub/extension-points.md)

## 5. Store control results for the diagram and other tools

As a platform engineer, I want control evaluations saved with the architecture version, so that reviewers can see them on the diagram and other tools can retrieve them.

- A successful run writes a `control-evaluation` decorator for each matched control with an applicable configuration check. Use `met` for passing checks and `not-met` with a finding for failed checks, insufficient evidence, or a check that could not run because the configuration is external. Keep the precise reason in the saved report. Each decorator passes the existing Standard, targets the evaluated version, identifies the control, and names the nodes or relationships it applies to where relevant.
- After reopening that version, an authorized reader can retrieve the saved decorators. The built-in overlay draws the applicable control results on their diagram elements.
- Hub reserves `control-evaluation` for the configured extension writer and rejects writes for that type from other principals. Requirements with no matching control appear in the mapping views without a control evaluation decorator.

[CALMGuard control results](../calm-guard/src/lib/agents/compliance-mapper.ts) · [Hub control evaluations](../docs/docs/working-with-calm/calm-hub.md#control-evaluations) · [Hub decorator writer settings](../docs/docs/calm-hub/mcp-and-api.md)

## 6. Run the same mapping through CLI and MCP

As a CI engineer, I want to run the Hub mapping through CLI or MCP, so that an existing review job can consume the results.

- Each published compliance command is available through `calm hub ext compliance <command>` and has a corresponding Hub MCP tool.
- An authorized caller can run the mapping for an explicit architecture and framework version and get structured results with the same requirement statuses, control references, and gaps as the designer for the same inputs and rule-set version.
- A request for an unsupported framework version or a version the caller cannot access returns a clear error through both interfaces.

[Issue #4017 extension commands](https://github.com/finos/architecture-as-code/issues/4017) · [Hub extension points](../docs/docs/calm-hub/extension-points.md)

## 7. Ask my assistant to draft a missing control

As an architect, I want to use my existing AI assistant to propose a CALM control for a gap, so that I can review it before changing the architecture.

- Given a mapping result, the `calm-ai` compliance tool guides my assistant to the requirement, rule-set version, and affected architecture, node, or relationship for the selected gap.
- The assistant uses the existing control creation tool to draft a CALM control for the appropriate scope, with a `requirement-url` that the mapping rule recognizes. The proposal explains which gap it addresses and leaves application of the change to the user.
- I can run the mapping and review its results with AI disabled. I use my own assistant when I want a proposal.

[CALMGuard remediator](../calm-guard/src/lib/agents/calm-remediator.ts) · [CALM control creation tool](../calm-ai/tools/control-creation.md)

## Release checks

- Verify that Hub loads the extension manifest. Include the extension in `build-calm-hub-extensions.yml`.
- Publish the supported frameworks, rule-set versions, and settings in the extension docs. List the extension in the extensions README and document the `calm-ai` tool.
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
