# CALM Hub compliance user stories for other personas

These stories cover compliance reviewers, platform engineers, CI engineers, and security reviewers. They describe the mapping, reporting, and integration that support the [architect’s workflow](4017-compliance-user-stories.md).

## US-10 Reproduce and explain a mapping result

As a compliance reviewer, I want to trace each result to a versioned rule, so that I can reproduce it and verify why a requirement applies.

[Phase 1](4017-compliance-plan.md#phase-1--identify-applicable-ccc-requirements) covers requirement applicability. [Phase 2](4017-compliance-plan.md#phase-2--install-the-sidecar-enforce-caller-access-and-check-control-coverage) adds control coverage and configuration checks.

- The extension starts with each threat and the elements it names. Versioned threat-to-requirement mappings for the selected framework release select candidate requirements for those elements. Each supported framework release has its own mappings and rules. Each result identifies the threat, affected element, framework release, rule-set version, requirement, rule, matched architecture signals, and any matching CALM controls.
- The mapper checks applicability only for requirements selected by a threat mapping and only against the conditions that mapping requires. A threat with no configured requirement mapping for the selected framework stays visible as an unmapped threat. For an applicable requirement, the mapping links controls with a recognized `requirement-url` at the relevant architecture, node, or relationship scope. If no control matches, the result records a gap. An explicit mismatch gives **Not applicable** for that element. If the mapper needs a missing field to decide whether the requirement applies, it records **Undetermined** and identifies the field.
- For a matched requirement entry, the mapper checks inline `config` using the pinned rules. It uses `requirement-url` as a match key and records an external `config-url` as unevaluated without fetching it. The saved report identifies the exact architecture version, assessment revision, framework release, and mapping and rule-set versions. The same inputs yield the same results with AI disabled.
- Tests cover a matching control, an applicable element with no matching control, passing and failing inline values, missing inline evidence, external-only configuration, and matches and explicit mismatches for each shipped applicability condition. If a shipped condition can be undetermined, tests also verify that the report identifies the affected element and missing field.

[CALMGuard compliance mapper](https://github.com/finos/architecture-as-code/blob/812cc00f70021ae6c60fdfbfaa366626fd4c2a5f/calm-guard/src/lib/agents/compliance-mapper.ts) · [CALMGuard deterministic pre-check](https://github.com/finos/architecture-as-code/blob/812cc00f70021ae6c60fdfbfaa366626fd4c2a5f/calm-guard/src/lib/learning/pre-check.ts)

## US-20 Store control results for the diagram and other tools

As a platform engineer, I want control evaluations saved with the architecture version, so that reviewers can see them on the diagram and other tools can retrieve them.

- A successful run writes a `control-evaluation` decorator for each control matched through the threat-driven mapping with an applicable configuration check. Use `met` for passing checks and `not-met` with a finding for failed checks, insufficient evidence, or a check that could not run because the configuration is external. Keep the precise reason in the saved report. Each decorator passes the existing Standard, targets the evaluated version, identifies the control, and names the nodes or relationships it applies to where relevant.
- After reopening that version, an authorized reader can retrieve the saved decorators. The built-in overlay draws the applicable control results on their diagram elements.
- Hub reserves `control-evaluation` for the configured extension writer and rejects writes for that type from other principals. Requirements with no matching control appear in the mapping views without a control evaluation decorator.

[CALMGuard control results](https://github.com/finos/architecture-as-code/blob/812cc00f70021ae6c60fdfbfaa366626fd4c2a5f/calm-guard/src/lib/agents/compliance-mapper.ts) · [Hub control evaluations](https://calm.finos.org/working-with-calm/calm-hub/#control-evaluations) · [Hub decorator writer settings](https://calm.finos.org/calm-hub/calm-hub-mcp-api/#decorator-write-rules)

## US-30 Run the same mapping through CLI and MCP

As a CI engineer, I want to run the Hub mapping through CLI or MCP, so that an existing review job can consume the results.

- Each published compliance command is available through `calm hub ext compliance <command>` and has a corresponding Hub MCP tool.
- An authorized caller supplies an explicit architecture version, its STRIDE assessment, and a supported control framework release. CCC is the only framework accepted in the first release. The same inputs and rule-set version produce the same threat findings, requirements, control references, and gaps as the designer.
- Both interfaces reject a missing or invalid assessment, a version mismatch, an unsupported framework release, or a request the caller cannot access.

[Issue #4017 extension commands](https://github.com/finos/architecture-as-code/issues/4017) · [Hub extension points](https://calm.finos.org/calm-hub/calm-hub-extension-points/#commands)

## US-40 Review a threat model against the framework

As a security reviewer, I want the analysis to start from the recorded threats and affected elements, so that I can see which controls address each threat in the assessed flow.

- Before mapping, the extension validates the assessment decorator against the STRIDE standard and checks that the flow and affected element IDs resolve in the selected architecture version. The report identifies the assessment and flow and lists each threat with its affected elements, classification, and status.
- For each configured threat-to-requirement mapping, the report shows the requirement, affected element, matching control, and configuration result. It distinguishes a missing control, a failed or unevaluated configuration check, and a threat with no configured mapping for the selected framework. A threat stays visible when there is no applicable control evidence.

[Submit Payment STRIDE sample](../../wt/4017-compliance-manager/calm-hub-extensions/compliance/fixtures/threat-model/submit-payment-no-controls.stride.threat-model.decorator.json)
