# CALM Hub compliance user stories for architects

These draft stories carry CALMGuard’s control mapping, gap review, and remediation workflow into CALM Hub and `calm-ai`. The MVP uses one valid STRIDE threat-model assessment per architecture version and one pinned FINOS Common Cloud Controls (CCC) catalog release. Each architecture version can have its own assessment and analysis. Reviewed mappings from STRIDE threats to CCC requirements determine which requirements to assess. Each threat’s affected elements determine where to check for controls. Reviewers can trace the results back to the threat and see it on the affected nodes and relationships. Support for multiple assessments per version and multiple frameworks is follow-up work. Rule-set ownership and a general overlay for unmapped requirements are open decisions. The proposal requires maintainer agreement and an owner before implementation. [Issue #4017](https://github.com/finos/architecture-as-code/issues/4017)

For this release, development is limited to `calm-hub-extensions/compliance`. The extension uses the existing Hub forms, designer tabs, and decorator views. [Potential CALM Hub UI updates](potential-update-calm-hub-ui.md) describes the limitations and possible follow-up work.

[User stories for compliance reviewers, platform engineers, CI engineers, and security reviewers](4017-compliance-user-stories-other-personas.md)

## US-01 Run the mapping for an architecture version

As an architect, I want to run compliance analysis from a threat-model assessment for the architecture version I am reviewing, so that I can check the controls that address the assessed threats before a design review.

- When I run the compliance action, it uses the STRIDE assessment for the architecture version on screen and the pinned CCC catalog release. The designer identifies both. I can reopen the saved results for that version.
- If the assessment is missing, invalid, for a different architecture version, or ambiguous because more than one is linked to the version, Hub explains the problem and rejects the run before evaluating controls or publishing results. An assessment is invalid if it fails the CALM STRIDE threat-model decorator standard or if its flow or any affected node or relationship ID does not resolve in the selected version.
- The action runs with my CALM Hub permissions. Hub rejects a request without the required access, writes no results for it, and applies its extension audit and request limits.
- If the mapping fails, the designer shows an error and distinguishes the failure from a completed run with no gaps. If the version has an unfinished publication, the designer shows its status and defers a new run until it completes. I can still run mapping for other versions.
- If the report exceeds the 1 MiB limit, I see a size error and can start a fresh run. If Hub rejects a write before saving the report, I see a write error and can start a fresh run once the failed attempt is closed. In both cases, the diagram stays as it was.

[CALMGuard Analyze button](https://github.com/finos/architecture-as-code/blob/812cc00f70021ae6c60fdfbfaa366626fd4c2a5f/calm-guard/src/components/dashboard/analyze-button.tsx)

See [threat-model validation](4017-compliance-user-stories-other-personas.md#us-40-review-a-threat-model-against-the-framework) and [mapping rules and reproducibility](4017-compliance-user-stories-other-personas.md#us-10-reproduce-and-explain-a-mapping-result).

## US-02 Review framework coverage in the designer

As an architect, I want to review coverage by threat for the architecture version on screen, so that I can see which threats need controls and which still need a requirement mapping.

- The compliance `designer-tab` shows the assessment, flow, and framework release. For each threat, it lists the affected elements, linked requirements with IDs and names, and any CALM controls that address those requirements. I can page through the findings. If a page fails to load, I can retry it while the report status stays visible.
- An applicable requirement with no matching control appears as a gap. The tab distinguishes gaps, mapped requirements, and requirements that do not apply. If a reviewed mapping needs an architecture field to determine applicability and that field is missing, the tab shows **Undetermined** for the affected element and identifies the missing field. It shows configuration results separately from coverage, including failed checks, insufficient evidence, and unevaluated external configuration.
- The Compliance tab opens the most recently saved report that matches the exact architecture version on screen, its assessment, and the pinned CCC release. If no report matches, it prompts me to run the analysis. I can open the report with read access. Selecting earlier reports is follow-up work.

[CALMGuard control matrix](https://github.com/finos/architecture-as-code/blob/812cc00f70021ae6c60fdfbfaa366626fd4c2a5f/calm-guard/src/components/dashboard/control-matrix.tsx)

## US-03 Inspect requirements for a node or relationship

As an architect, I want to see the requirements and gaps for a selected node or relationship, so that I know where a missing control belongs.

- In the compliance designer tab, selecting a node or relationship shows the requirements that apply to that element, the controls that address them, and any gaps for that element. Selecting a different element updates the findings within the same report.
- The selected element shows the threats that name it and the related control findings. A threat on a relationship appears on an endpoint only if the threat also names that node.
- If a threat names the selected element and has no mapping in the pinned CCC rule set, the panel shows the threat and says that its framework mapping is missing, even if there are no requirement rows.
- When a completed mapping confirms that no requirements apply to an element, the panel says so. If applicability is **Undetermined**, the panel shows which field is missing. If there is no saved report for the architecture version on screen, the tab prompts me to run the analysis.

[CALMGuard architecture graph](https://github.com/finos/architecture-as-code/blob/812cc00f70021ae6c60fdfbfaa366626fd4c2a5f/calm-guard/src/components/graph/architecture-graph.tsx) · [Hub extension points](https://calm.finos.org/calm-hub/calm-hub-extension-points/#designer-tab)

## US-04 Ask my assistant to draft a missing control

As an architect, I want to use my existing AI assistant to propose a CALM control for a gap, so that I can review it before changing the architecture.

- From a recommended control in the compliance tab, I can get a draft request for my existing assistant. The request includes the selected threat, affected element, framework requirement, rule-set version, and control definition guidance. I can copy the request into my assistant.
- The assistant uses the existing control creation tool to draft a CALM control at the recommended scope, with a `requirement-url` that the mapping rule recognizes. The draft includes the recommended configuration and identifies any evidence I still need to supply. I review the draft and decide whether to apply it.
- When I start from a threat finding with a mapped gap, the proposal identifies the threat and the requirement it addresses. If the threat has no framework mapping, the assistant identifies the missing link for review.
- I can run the mapping and review its results with AI disabled. I use my own assistant when I want a proposal.

[CALMGuard remediator](https://github.com/finos/architecture-as-code/blob/812cc00f70021ae6c60fdfbfaa366626fd4c2a5f/calm-guard/src/lib/agents/calm-remediator.ts) · [CALM control creation tool](https://github.com/finos/architecture-as-code/blob/main/calm-ai/tools/control-creation.md)

## US-05 See threat findings on the architecture diagram

As an architect, I want to see threat badges on affected nodes and relationships, so that I can find where a threat applies while reviewing the architecture.

- The Diagram legend has a **Threat findings** overlay that I can turn on or off independently of **Control evaluations**. An identified threat adds an amber badge to each node or relationship named by that threat. Badge colour reflects the threat status mapping, and the report shows control evaluation outcomes separately.
- Clicking a badge opens Hub’s list of threat labels and statuses for that element. I can select the element and open the compliance tab to review the version’s CCC report. For each mapped requirement, the tab shows its ID and name, a short summary of how the recommended control mitigates the threat, where the CALM control belongs, and what configuration or evidence to provide. This guidance is available when the architecture has no matching control. If a threat has no mapping in the pinned CCC release, the details say so.
- For the Submit Payment sample, the **Mobile App → API Gateway** relationship shows access token replay, payment tampering in transit, and payment endpoint flooding. The **API Gateway** node shows replay and flooding. The **Payments DB** node shows card data exposure from storage. These findings appear even when the architecture declares no controls.
- The diagram shows shared findings for the architecture version. During publication, the diagram can show partial findings, including a mix of old and new findings on a rerun. After publication completes, the next diagram refresh shows the new set. Opening a report leaves the diagram as it is.
- Findings appear on the evaluated architecture version when I reopen it. After publication completes, results for resolved or removed threats and elements the threat no longer names are cleared. The badge stays if another active finding still applies. The Compliance tab identifies the assessment and shows **Publishing findings** during publication or **Publication incomplete** when interrupted. Both states warn that the diagram may show partial results. The tab labels the report **Published** after all findings and removals are confirmed and Hub saves the completion status. It shows **Stale** separately when the report no longer reflects the current inputs or mapper version, even if publication completed.
- If I have write access, I can use **Resume publication** after an interruption. The tab identifies the saved report for that run. If a write failure interrupts publication, the action tells me to resume after the write problem is resolved. I can still open the saved report, and the tab shows **Publication incomplete** even if Hub could not save the latest progress. I can still open the unfinished report if the assessment was replaced or removed, or if more than one assessment now applies. The tab explains the change, and resume uses the saved report. It preserves one finding per threat. Retrying a completed run leaves the diagram as it is. Once publication completes, I can start a new run with the current assessment.

- If my run saves a report but publication stops, the tab refreshes to show the saved report and **Resume publication**. If Hub times out after the report is saved, I can use **Send again** to recover the same run without creating a second report.
- If Compliance Manager detects that another writer changed the saved publication progress, the tab explains why I cannot resume publication or start a new run for that version.

The extension manifest defines the overlay. The analysis publishes one derived decorator per threat to the evaluated version. It copies that threat’s own affected element IDs into the record’s top-level `applies-to`, so Hub can show each finding on the right node or relationship. The STRIDE assessment remains the source of the threat details.

[Hub decorator views](https://calm.finos.org/calm-hub/calm-hub-decorator-views/)

See [how control evaluation results are stored](4017-compliance-user-stories-other-personas.md#us-20-store-control-results-for-the-diagram-and-other-tools).
