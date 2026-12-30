# CALM Hub compliance user stories for architects

These stories help an architect decide which CALM controls mitigate the threats in a STRIDE assessment. The architect gives a CALM architecture version and its STRIDE assessment. The extension matches existing assessment classifications to reviewed FINOS Common Cloud Controls (CCC) objectives from a pinned release. For each threat and affected element, it recommends one of five outcomes:

| Outcome | Meaning |
|---|---|
| **Declared** | The architecture has a control whose requirement schema declares the rule's CCC requirement ID, at a permitted scope. |
| **Reuse existing** | A control requirement schema in this Hub declares that ID, but the architecture does not use it. |
| **Define new** | No control requirement schema in this Hub declares that ID. A new one must be written. |
| **Unmapped** | The threat has no reviewed mapping. |
| **Undetermined** | A reviewed rule needs an architecture field to decide if it applies, and the field is missing. |

The MVP supports one STRIDE assessment per architecture version and one pinned CCC release. Support for several assessments or frameworks, run recovery, and report history is follow-up work. Development is limited to `calm-hub-extensions/compliance`. It uses the existing Hub forms, designer tabs, and decorator views. [Issue #4017](https://github.com/finos/architecture-as-code/issues/4017)

[User stories for compliance reviewers, platform engineers, CI engineers, and security reviewers](4017-compliance-user-stories-other-personas.md)

## US-01 Run the analysis for an architecture version

As an architect, I want to run the analysis for the architecture version I am reviewing, so that I get control recommendations for its assessed threats.

- The run uses the STRIDE assessment linked to the version on screen and the pinned CCC release. The designer shows both. I can reopen the latest saved report.
- Hub rejects the run, and writes nothing, if the assessment is missing, invalid, for another version, or ambiguous. The error names the invalid field or unknown ID.
- The run uses my Hub permissions. Hub rejects a caller without access and applies its audit and request limits.
- If the run fails, the designer shows the error and does not treat it as a completed run with no gaps. If a run stops part-way, I run it again. A rerun is safe and leaves one current finding per threat.
- If the report is over 1 MiB, I see a size error and nothing is saved.

## US-02 Review recommended controls by threat

As an architect, I want to see recommended controls for each threat, so that I know which threats need a control and what kind.

- The compliance `designer-tab` shows the assessment, flow and CCC release. For each threat it lists the affected elements, the linked CCC requirements, and an outcome for each element.
- **Declared** shows the schema URL that satisfied the requirement, so I can check it.
- **Reuse existing** shows the matching Hub control requirement schemas, the recommended scope, and what configuration or evidence I must supply.
- **Define new** shows what the control must achieve and the CCC objective it addresses.
- **Unmapped** shows the threat ID and affected elements so I can report the mapping gap to the rule-set maintainer. I can complete the analysis without reviewing or editing the rule set. [Rule-set maintainer workflow](4017-compliance-user-stories-other-personas.md#us-50-update-the-rule-set-for-a-reported-mapping-gap).
- **Undetermined** shows the affected element and names the missing field. It stays visible when another element has a matching control.
- I can page through the findings. If a page fails to load, I can retry it while the summary stays visible.
- With no matching report, the tab asks me to run the analysis.

## US-03 Inspect an element

As an architect, I want to see the threats and recommended controls for a selected node or relationship, so that I know where a control belongs.

- Selecting an element filters the same report. It shows the threats that name the element and their outcomes.
- A threat on a relationship appears on an endpoint only if the threat also names that node.
- If a threat names the element and is unmapped, the panel shows the threat and its missing mapping, even with no requirement rows.
- If the completed run confirms that no requirement applies, the panel says so. If applicability is **Undetermined**, the panel names the missing field. A missing report is shown differently.

[Hub extension points](https://calm.finos.org/calm-hub/calm-hub-extension-points/#designer-tab)

## US-04 Draft a reused control

As an architect, I want the CALM AI Assistant to draft the control entry for a **Reuse existing** recommendation, so that I can review it before changing the architecture.

- I have set up the CALM AI Assistant with `calm init-ai`. The tab gives me a request to copy into it. It includes the threat, element, requirement, rule-set version, scope, `requirement-url`, and configuration and evidence guidance.
- The CALM AI Assistant uses the existing [control creation tool](https://github.com/finos/architecture-as-code/blob/main/calm-ai/tools/control-creation.md) to draft the entry. I review it and decide whether to apply it.
- After I apply it and rerun, the same recommendation changes to **Declared**.

## US-05 Draft a new control

As an architect, I want the CALM AI Assistant to draft a new control for a **Define new** recommendation, so that I can add a control that does not exist yet.

- The copied request includes the threat, element, CCC objective, the intended mitigation, and why no Hub requirement schema fits.
- The CALM AI Assistant drafts a control requirement schema and a configuration. The schema declares the CCC requirement ID in `framework-mappings`, so the next run recognizes it with no rule-set change. It labels both as a proposal for review.
- I review the draft. I publish the new requirement to Hub and add the control to the architecture with the CALM AI Assistant and the existing Hub tools. The extension does not publish it. After I rerun, the recommendation changes to **Declared**.
- Analysis works with AI disabled. I use the CALM AI Assistant only when I want a draft.

## US-06 See threat findings on the diagram

As an architect, I want threat badges on affected nodes and relationships, so that I can find where a threat applies.

- The Diagram legend has a **Threat findings** overlay, which I turn on or off independently of **Control evaluations**. Each identified threat adds an amber badge to every element it names.
- Clicking a badge shows the threat labels and statuses. I can open the compliance tab for details.
- For Submit Payment with no declared controls, **Mobile App → API Gateway** shows replay, tampering and flooding. **API Gateway** shows replay and flooding. **Payments DB** shows card data exposure.
- A rerun updates findings by threat. It retires findings for removed threats and clears elements that a threat no longer names. A badge stays if another finding still applies.

The extension manifest defines the overlay. The analysis publishes one derived decorator per threat to the evaluated version. It copies that threat's affected element IDs into the record's top-level `applies-to`. The STRIDE assessment remains the source of the threat details.

[Hub decorator views](https://calm.finos.org/calm-hub/calm-hub-decorator-views/)
