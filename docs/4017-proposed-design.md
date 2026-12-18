# CALM Hub compliance extension design

Build a sidecar in `calm-hub-extensions/compliance` for one CALM Hub. The first release uses existing Hub extension points and a reviewed rule set for one pinned FINOS Common Cloud Controls (CCC) catalog release. The architect selects a STRIDE assessment for the architecture version on screen. The extension maps its threats to framework requirements and CALM controls, stores the report in CALM Hub, and publishes threat findings on the diagram.

[Issue #4017](https://github.com/finos/architecture-as-code/issues/4017) · [Architect stories](4017-compliance-user-stories.md) · [Potential CALM Hub UI updates](potential-update-calm-hub-ui.md)

## Integration with CALM Hub

```mermaid
flowchart TB
    Assistant["Architect's existing assistant"]

    subgraph Hub["Existing CALM Hub"]
        Registry["Extension registry"]
        Designer["Designer run form and compliance tab"]
        Proxy["Extension proxy"]
        Architectures["Architecture version API"]
        Decorators["Decorator API and store"]
        Threats["Threat findings overlay and standard badge details"]
        Controls["Control evaluations overlay"]
    end

    subgraph Compliance["Compliance extension"]
        Manifest["extension.json"]
        Sidecar["HTTP sidecar"]
        Mapper["Threat-driven mapper"]
        Rules["Versioned framework rules"]
    end

    Manifest -->|Hub loads at startup| Registry
    Registry -->|Registers form and tab| Designer
    Registry -->|Registers decorator view| Threats
    Designer -->|Run for version, assessment, and framework or read report| Proxy
    Proxy -->|Signed caller identity and request| Sidecar
    Sidecar -->|Inspector blocks via proxy| Designer
    Sidecar -->|Fetch exact version| Architectures
    Decorators -->|Return STRIDE assessment| Sidecar
    Sidecar <-->|Read and write reports and publication progress| Decorators
    Sidecar -->|Validate and publish threat decorators| Decorators
    Sidecar -->|Pass validated architecture and assessment| Mapper
    Rules --> Mapper
    Mapper -->|Return findings, coverage, and configuration results| Sidecar
    Decorators -->|Threat decorators for the evaluated version| Threats
    Decorators -->|Control evaluation decorators| Controls
    Designer -->|Architect copies a draft request| Assistant
```

## Compliance extension components

| Component | Functionality |
|---|---|
| **`extension.json`** | Declares routes and permission scopes. Registers the resource-targeted run form, the compliance `designer-tab`, and the **Threat findings** decorator view. |
| **HTTP sidecar** | Verifies signed requests and checks the caller’s access to the architecture version and assessment before using service credentials. Validates the version, assessment, and framework before calling the mapper. Validates compliance decorator payloads against extension-owned schemas before writing them through Hub’s decorator API, and returns Hub-rendered blocks for report review. |
| **Deterministic mapper** | Starts with each threat and the CALM IDs it names. Uses the selected framework rules to find applicable requirements, match controls by `requirement-url`, and check declared configuration. Records unmapped threats, requirement gaps, and configuration outcomes separately. |
| **Versioned framework rules** | Provide requirement IDs and names, threat mappings, applicability tests, accepted requirement URLs, configuration checks, and recommended controls. Each rule set identifies its framework, catalog release, and version. CCC is the only first-release choice. |
| **Report store** | Stores each completed mapping report as a `compliance-report` decorator on the exact architecture version. Queries Hub by namespace, decorator type, and target. Selects the report by assessment ID and framework release. Records the assessment revision, mapping and rule-set versions, and input digests. Checks the caller’s access when reopening a report and identifies stale inputs. |

## Design for US-01 through US-05

| Story | Proposed design |
|---|---|
| [US-01 · Run the mapping](4017-compliance-user-stories.md#us-01-run-the-mapping-for-an-architecture-version) | Bind the form to the version on screen. Offer STRIDE assessments for that version and show CCC and its catalog release. Reject missing, invalid, or wrong-version assessments and unauthorized requests before evaluation or publication. Use Hub’s existing extension audit and request limits. Present a failed run separately from a completed run with zero gaps. |
| [US-02 · Review coverage](4017-compliance-user-stories.md#us-02-review-framework-coverage-in-the-designer) | Show the assessment, flow, and framework release. For each threat, list its affected elements, linked requirements with IDs and names, and matching controls. Distinguish threats with no mapping and show requirement coverage as **Mapped**, **Gap**, or **Not applicable**. Show configuration outcomes separately, including failed checks, insufficient evidence, and unevaluated external configuration. Prompt for a run when the selected version, assessment, and framework have no report. |
| [US-03 · Inspect an element](4017-compliance-user-stories.md#us-03-inspect-requirements-for-a-node-or-relationship) | Use the designer tab’s node and relationship selection context to update the findings for the selected CALM ID. Include a relationship threat on an endpoint only if the threat also names that node. Distinguish a missing report from a completed report with no applicable requirements for the selected element. |
| [US-04 · Draft a missing control](4017-compliance-user-stories.md#us-04-ask-my-assistant-to-draft-a-missing-control) | Provide a draft request in the compliance tab for the architect to copy into their existing assistant. Include the threat, affected element, framework requirement, rule-set version, recommended scope, accepted `requirement-url`, configuration and evidence guidance, and the existing control creation tool. For an unmapped threat, give the assistant the context to identify the missing framework link. The architect reviews the draft before applying it. Analysis and review work with AI disabled. |
| [US-05 · See threat findings](4017-compliance-user-stories.md#us-05-see-threat-findings-on-the-architecture-diagram) | Register an independently toggleable **Threat findings** view and map identified threats to amber. Hub’s standard badge details list threat labels and statuses. The compliance tab shows the assessment published to the diagram and provides framework-specific requirements, mitigation guidance, control scope, and evidence for a selected element, including when no matching control exists. |

## Decorator storage and validation

Use a writable CALM Hub deployment for compliance decorators. Store publication progress in a separate compact decorator on the same version so retries can update progress without copying the full report. The extension validates its compliance decorator payloads for the MVP. Use distinct decorator types for reports and publication progress so the **Threat findings** overlay matches only threat findings.

Verify that representative reports fit Hub’s 1 MiB per-decorator limit and that Hub’s decorator read permissions suit the report contents. If the extension moves beyond the MVP, consider adding the compliance schemas to CALM Hub so it can enforce schema validation on writes from any client.

[Hub decorator writes, validation, and storage limits](../../wt/4017-compliance-manager/docs/docs/calm-hub/mcp-and-api.md#decorator-targets)

## Threat publication and recovery

Publish one derived decorator per threat. Target the exact architecture version, reference the source assessment and threat, and copy that threat’s affected CALM IDs into the top-level `applies-to`. Publish findings even when the architecture has no declared controls or the framework has no mapping for a threat.

Publish one shared assessment per architecture version. Reopening a report is read-only. When an authorized run publishes another assessment, reconcile the previous assessment’s threat decorators with the new set. Keep publication progress in its own Hub decorator and reference the report. Serialize publication per version, use stable threat identities, and reconcile writes already accepted by Hub before retrying. Update changed `applies-to` lists and retire stale findings so removed threats or affected IDs clear from the diagram. Show incomplete publication until all writes are reconciled.

For Submit Payment with no declared controls, the Mobile App → API Gateway relationship shows replay, tampering, and flooding. API Gateway shows replay and flooding, and Payments DB shows card data exposure. Verify that reopening restores the findings, a retry counts each finding once, and removing a threat or affected ID clears the corresponding result.

The built-in **Control evaluations** overlay is separate from threat publication. Control evaluation decorators and CLI/MCP routes are covered by the [other persona stories](4017-compliance-user-stories-other-personas.md).

[Hub selection context](../../wt/4017-compliance-manager/docs/docs/calm-hub/extension-points.md#context) · [Hub decorator views](https://calm.finos.org/calm-hub/calm-hub-decorator-views/)
