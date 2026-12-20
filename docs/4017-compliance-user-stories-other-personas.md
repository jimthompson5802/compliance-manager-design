# CALM Hub compliance user stories for other personas

These stories cover compliance reviewers, platform engineers, CI engineers, security reviewers, and rule-set maintainers. They describe the mapping, reporting, and integration that support the [architect's workflow](4017-compliance-user-stories.md). Outcomes are **Declared**, **Reuse existing**, **Define new**, **Unmapped**, **Undetermined** and **Not applicable**.

## US-10 Reproduce and explain a mapping result

As a compliance reviewer, I want to trace each result to a versioned rule, so that I can reproduce it and verify why a requirement applies.

[Phase 1](4017-compliance-plan.md#phase-1--mapper-and-rule-set) covers the mapper and rule set. [Phase 3](4017-compliance-plan.md#phase-3--harden-the-run-and-publication) adds input checks and report integrity.

- The extension starts with each threat and the elements it names. Versioned mappings match the exact scheme and value of each existing assessment classification and select requirements for those elements. Each supported framework release has its own mappings and rules. Each result identifies the threat, affected element, framework release, rule-set version, requirement, rule, matched architecture signals, outcome, and any matching CALM controls.
- The mapper checks applicability only for requirements selected by a threat mapping and only against the conditions that mapping requires. An explicit mismatch gives **Not applicable** for that element. If the mapper needs a missing field to decide, it records **Undetermined** and identifies the field. A threat with no configured mapping stays visible as **Unmapped**.
- For an applicable requirement, the mapper looks for a control at the permitted architecture, node, or relationship scope whose requirement schema declares the rule's CCC requirement ID in `framework-mappings`. A match gives **Declared**. Without a match, the result is **Reuse existing** if a Hub control requirement schema declares that ID, and **Define new** if none does. The report names the matched schema URLs. The mapper does not check configuration values.
- The saved report identifies the exact architecture version, assessment revision, framework release, and mapping and rule-set versions. The same inputs, including the Hub's control requirement schemas, give the same results with AI disabled.
- Tests cover **Declared**, **Reuse existing** and **Define new**, including a requirement schema published after the rule set was reviewed. For each shipped applicability condition, tests cover a match and an explicit mismatch. If a shipped condition can be undetermined, tests also verify that the report identifies the affected element and missing field, including when another element has a matching control.

## US-20 Store control results for the diagram and other tools

Follow-up work.

As a platform engineer, I want control evaluations saved with the architecture version, so that reviewers can see them on the diagram and other tools can retrieve them.

- Write a `control-evaluation` decorator for each evaluated control matched through the threat-driven mapping. Keep the reason for the evaluation result in the saved report. Each decorator passes the existing Standard, targets the evaluated version, identifies the control, and names the nodes or relationships it applies to where relevant.
- After reopening that version, an authorized reader can retrieve the saved decorators. The built-in overlay draws the applicable control results on their diagram elements.
- Hub reserves `control-evaluation` for the configured extension writer and rejects writes for that type from other principals. Requirements with no matching control (**Reuse existing** and **Define new**) appear in the mapping views without a control evaluation decorator.

[Hub control evaluations](https://calm.finos.org/working-with-calm/calm-hub/#control-evaluations) · [Hub decorator writer settings](https://calm.finos.org/calm-hub/calm-hub-mcp-api/#decorator-write-rules)

## US-30 Run the same mapping through CLI and MCP

Follow-up work.

As a CI engineer, I want to run the Hub mapping through CLI or MCP, so that an existing review job can consume the results.

- Each published compliance command is available through `calm hub ext compliance <command>` and has a corresponding Hub MCP tool.
- An authorized caller supplies an explicit architecture version, its STRIDE assessment, and a supported control framework release. CCC is the only framework accepted in the first release. The same inputs and rule-set version produce the same threat findings, requirements, control references, and outcomes as the designer.
- Both interfaces reject a missing or invalid assessment, a version mismatch, an unsupported framework release, or a request the caller cannot access.
- A failed run returns an error and is not reported as a run with no gaps. A rerun is safe.

[Issue #4017 extension commands](https://github.com/finos/architecture-as-code/issues/4017) · [Hub extension points](https://calm.finos.org/calm-hub/calm-hub-extension-points/#commands)

## US-40 Review a threat model against the framework

As a security reviewer, I want the analysis to start from the recorded threats and affected elements, so that I can see which controls address each threat in the assessed flow.

- Before mapping, the extension validates the assessment decorator against the STRIDE standard and checks that the flow and affected element IDs resolve in the selected architecture version. The report identifies the assessment and flow and lists each threat with its affected elements, classification, and status.
- For each configured threat-to-requirement mapping, the report shows the requirement, affected element, outcome, and any matching control. It distinguishes a declared control, a reusable Hub control requirement, and a requirement that needs a new control. It also distinguishes these from a threat with no mapping for the selected framework.

[Submit Payment STRIDE sample](../../wt/4017-compliance-manager/calm-hub-extensions/compliance/fixtures/threat-model/submit-payment-no-controls.stride.threat-model.decorator.json)

## US-50 Update the rule set for a reported mapping gap

As a rule-set maintainer, I want to review a reported **Unmapped** threat against the pinned CCC catalog so that future runs can recommend controls when a requirement fits.

- The architect can report the gap through an existing project issue or support channel. The report includes the assessment reference, threat ID, and affected element IDs.
- I check the threat against the pinned CCC catalog. If a requirement fits, I add the mapping, test the expected result, and get approval from the rule-set reviewer before releasing a new rule-set version.
- When the new version is available, the architect can rerun the assessment and see the mapped result. If no requirement fits, the threat remains **Unmapped** for manual assessment.
