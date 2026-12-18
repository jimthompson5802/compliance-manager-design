# CALM Hub compliance user stories for architects

These draft stories carry CALMGuard’s control mapping, gap review, and remediation workflow into CALM Hub and `calm-ai`. Every compliance analysis starts with a valid STRIDE threat-model assessment for the architecture version under review. The threats and their affected elements determine which framework requirements to assess and where to check for controls. Reviewers can trace the results back to the threat and see it on the affected nodes and relationships. The architect selects the control framework for each run. FINOS Common Cloud Controls (CCC) is the only supported framework in the first release. Adding a framework such as PCI DSS or SOX gives the architect another choice for analyzing the same assessment. Rule-set ownership and a general overlay for unmapped requirements are open decisions. The proposal requires maintainer agreement and an owner before implementation. [Issue #4017](https://github.com/finos/architecture-as-code/issues/4017)

For this release, development is limited to `calm-hub-extensions/compliance`. The extension uses the existing Hub forms, designer tabs, and decorator views. [Potential CALM Hub UI updates](potential-update-calm-hub-ui.md) describes the limitations and possible follow-up work.

[User stories for compliance reviewers, platform engineers, CI engineers, and security reviewers](4017-compliance-user-stories-other-personas.md)

## US-01 Run the mapping for an architecture version

As an architect, I want to run compliance analysis from a threat-model assessment for the architecture version I am reviewing, so that I can check the controls that address the assessed threats before a design review.

- To run the compliance action, I select a STRIDE assessment for the architecture version on screen and a control framework. The designer shows CCC as the only available choice in the first release and identifies the CCC catalog release used for the run. I can reopen the saved results for that version, assessment, and framework.
- The selected framework determines which requirements and controls the analysis considers for the threats in the assessment. When another framework is supported, I can select it and rerun the same assessment to see the controls it calls for.
- If the assessment is missing, invalid, or for a different architecture version, Hub explains the problem and rejects the run before evaluating controls or publishing results.
- The action runs with my CALM Hub permissions. Hub rejects a request without the required access, writes no results for it, and applies its extension audit and request limits.
- If the mapping fails, the designer shows an error and distinguishes the failure from a completed run with no gaps.

[CALMGuard Analyze button](../calm-guard/src/components/dashboard/analyze-button.tsx)

See [threat-model validation](4017-compliance-user-stories-other-personas.md#us-40-review-a-threat-model-against-the-framework) and [mapping rules and reproducibility](4017-compliance-user-stories-other-personas.md#us-10-reproduce-and-explain-a-mapping-result).

## US-02 Review framework coverage in the designer

As an architect, I want to review coverage by threat for the architecture version on screen, so that I can see which threats need controls and which still need a requirement mapping.

- The compliance `designer-tab` shows the assessment, flow, and framework release. For each threat, it lists the affected elements, linked requirements with IDs and names, and any CALM controls that address those requirements.
- An applicable requirement with no matching control appears as a gap. The tab distinguishes gaps, mapped requirements, and requirements that do not apply. It shows configuration results separately from coverage, including failed checks, insufficient evidence, and unevaluated external configuration.
- The designer opens the saved report for the selected architecture version, assessment, and framework. If that combination has no report, it prompts me to run the analysis. When several frameworks are supported, I can open each framework’s results for the same assessment.

[CALMGuard control matrix](../calm-guard/src/components/dashboard/control-matrix.tsx)

## US-03 Inspect requirements for a node or relationship

As an architect, I want to see the requirements and gaps for a selected node or relationship, so that I know where a missing control belongs.

- In the compliance designer tab, selecting a node or relationship shows the requirements that apply to that element, the controls that address them, and any gaps for that element. Selecting a different element updates the results.
- The selected element shows the threats that name it and the related control findings. A threat on a relationship appears on an endpoint only if the threat also names that node.
- When an element has no applicable requirements in a completed mapping, the panel says so. If there is no saved report for the selected version, assessment, and framework, the tab prompts me to run the analysis.

[CALMGuard architecture graph](../calm-guard/src/components/graph/architecture-graph.tsx) · [Hub extension points](../docs/docs/calm-hub/extension-points.md)

## US-04 Ask my assistant to draft a missing control

As an architect, I want to use my existing AI assistant to propose a CALM control for a gap, so that I can review it before changing the architecture.

- From a recommended control in the compliance tab, I can get a draft request for my existing assistant. The request includes the selected threat, affected element, framework requirement, rule-set version, and control definition guidance. I can copy the request into my assistant.
- The assistant uses the existing control creation tool to draft a CALM control at the recommended scope, with a `requirement-url` that the mapping rule recognizes. The draft includes the recommended configuration and identifies any evidence I still need to supply. I review the draft and decide whether to apply it.
- When I start from a threat finding with a mapped gap, the proposal identifies the threat and the requirement it addresses. If the threat has no framework mapping, the assistant identifies the missing link for review.
- I can run the mapping and review its results with AI disabled. I use my own assistant when I want a proposal.

[CALMGuard remediator](../calm-guard/src/lib/agents/calm-remediator.ts) · [CALM control creation tool](../calm-ai/tools/control-creation.md)

## US-05 See threat findings on the architecture diagram

As an architect, I want to see threat badges on affected nodes and relationships, so that I can find where a threat applies while reviewing the architecture.

- The Diagram legend has a **Threat findings** overlay that I can turn on or off independently of **Control evaluations**. An identified threat adds an amber badge to each node or relationship named by that threat. Badge colour reflects the threat status mapping, and the report shows control evaluation outcomes separately.
- Clicking a badge opens Hub’s list of threat labels and statuses for that element. I can select the element and open the compliance tab to review the report for the published assessment and my chosen framework. For each mapped requirement, the tab shows its ID and name, a short summary of how the recommended control mitigates the threat, where the CALM control belongs, and what configuration or evidence to provide. This guidance is available when the architecture has no matching control. If a threat has no mapping in the selected framework, the details say so.
- For the Submit Payment sample, the **Mobile App → API Gateway** relationship shows access token replay, payment tampering in transit, and payment endpoint flooding. The **API Gateway** node shows replay and flooding. The **Payments DB** node shows card data exposure from storage. These findings appear even when the architecture declares no controls.
- The diagram shows one published assessment per architecture version, shared by everyone viewing that version. The compliance tab identifies that assessment. I can open reports for other assessments and frameworks without changing the diagram. When an authorized run publishes a different assessment for the same version, its findings replace the previous assessment’s badges.
- Findings appear on the evaluated architecture version when I reopen it. A retry does not duplicate findings. After a successful reassessment, results for resolved or removed threats and elements the threat no longer names are cleared. The badge stays if another active finding still applies. The report indicates when publication is incomplete.

The extension manifest defines the overlay. The analysis publishes one derived decorator per threat to the evaluated version. It copies that threat’s own affected element IDs into the record’s top-level `applies-to`, so Hub can show each finding on the right node or relationship. The STRIDE assessment remains the source of the threat details.

[Hub decorator views](https://calm.finos.org/calm-hub/calm-hub-decorator-views/)

See [how control evaluation results are stored](4017-compliance-user-stories-other-personas.md#us-20-store-control-results-for-the-diagram-and-other-tools).
