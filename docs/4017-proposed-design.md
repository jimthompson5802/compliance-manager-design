# CALM Hub compliance extension design

Build `calm-hub-extensions/compliance` as a stateful sidecar for one CALM Hub. The designer, CLI, and MCP use the same deterministic mapper and saved report. For the MVP, ship a reviewed subset of one pinned FINOS Common Cloud Controls (CCC) catalog release. The report shows coverage by requirement. The built-in diagram badges show the outcome of checks on declared CALM configuration.

[Issue #4017](https://github.com/finos/architecture-as-code/issues/4017) · [Architect stories](4017-compliance-user-stories.md) · [Stories for other personas](4017-compliance-user-stories-other-personas.md) · [FINOS CCC catalog releases](https://ccc.finos.org/ecosystems/github-releases/)

## Integration with CALM Hub

```mermaid
flowchart TB
    CLI["CALM CLI"]
    Assistant["User's assistant with the calm-ai prompt"]

    subgraph Hub["Existing CALM Hub"]
        Registry["Extension registry"]
        Designer["Designer inspector"]
        MCP["Extension commands via MCP"]
        Proxy["Extension proxy"]
        Architectures["Architecture version API"]
        Decorators["Decorator API and store"]
        Overlay["Built-in control-evaluation overlay"]
    end

    subgraph Compliance["Proposed compliance extension"]
        Manifest["extension.json"]
        Sidecar["HTTP sidecar"]
        Mapper["Deterministic mapper"]
        Rules["Versioned CCC rule sets"]
        Reports["Saved reports and publication progress"]
    end

    Manifest -->|Hub loads at startup| Registry
    Registry -->|UI contributions| Designer
    Registry -->|Command definitions| MCP
    Registry -->|Command discovery| CLI
    Assistant -->|Read a gap for drafting| MCP
    CLI -->|Run or read a mapping| Proxy
    MCP -->|Run or read a mapping| Proxy
    Designer -->|Run action or request a report view| Proxy
    Proxy -->|Authorized request with signed caller identity| Sidecar
    Sidecar -->|Report JSON or UI blocks via Hub| Proxy
    Sidecar -->|Fetch exact version with service credentials| Architectures
    Sidecar -->|Run mapping| Mapper
    Rules --> Mapper
    Mapper -->|Return coverage and evaluation results| Sidecar
    Sidecar <-->|Save or read report| Reports
    Sidecar -->|Publish evaluations as reserved writer| Decorators
    Decorators -->|Supply saved evaluations| Overlay
```

## Compliance extension components

| Component | Functionality |
|---|---|
| **`extension.json`** | Declares the extension ID, Hub API version, routes, and permission scopes. It registers the run action, report views, and CLI/MCP commands so Hub can validate and expose them at startup. |
| **HTTP sidecar** | Runs alongside Hub as a separate HTTP service. It verifies Hub’s signed requests, validates the requested architecture and framework versions, and fetches the exact CALM document using its service credentials. It calls the mapper, saves the run, and publishes evaluations through Hub’s decorator API. It returns the report as structured JSON for CLI and MCP and as blocks for Hub to render in the inspector. |
| **Deterministic mapper** | Takes a CALM document and a selected rule set. It checks applicability at architecture, node, and relationship scope, matches controls by their requirement URLs, and checks the declared configuration of matched controls. It returns requirement coverage, element-level evidence and gaps, and control evaluation outcomes. The same inputs give the same result. |
| **Versioned CCC rule sets** | Supply the reviewed requirement IDs and names, applicability predicates, accepted CALM requirement URLs, and configuration checks. Each immutable file identifies its CCC catalog release and rule-set version so a reviewer can trace a result to the exact rules used. |
| **Saved reports and publication progress** | Keeps the results, input evidence, and architecture and rule-set digests in durable sidecar storage. It supplies reports by architecture version and records which evaluations Hub has accepted so a retry can resume an incomplete publication. |

## Design for the seven stories

| Story | Proposed design |
|---|---|
| [Architect US-01 · Run the mapping](4017-compliance-user-stories.md#us-01-run-the-mapping-for-an-architecture-version) | Add a **Run compliance mapping** action in the designer inspector. Label it with the supported catalog version. Use a resource-targeted Hub form when users can choose a version. Submit the exact architecture version on screen. Hub applies its write scope, audit, and request limits. The sidecar verifies the signed call and checks the caller’s read permission before fetching the version. The designer shows a failed run separately from a completed report with zero gaps. |
| [Other personas US-10 · Reproduce and explain](4017-compliance-user-stories-other-personas.md#us-10-reproduce-and-explain-a-mapping-result) | Ship immutable rule-set files with the catalog release, rule-set version, requirement and rule IDs, applicability predicates, accepted `requirement-url` values, and configuration checks. Evaluate applicability per architecture, node, or relationship. Record the architecture and rule-set digests and the matched signals. Use stable ordering so identical inputs give identical mapping results. |
| [Architect US-02 · Review coverage](4017-compliance-user-stories.md#us-02-review-framework-coverage-in-the-designer) | Use a `designer-tab` with Hub-rendered stats and a filterable table. Show the catalog release and rule-set version, then each requirement’s ID, name, status, and matching controls. Use **Mapped**, **Gap**, and **Not applicable**. Show the report for the version on screen and prompt the user to run a mapping if it has none. If that version’s content has changed, mark the earlier report as stale. |
| [Architect US-03 · Inspect an element](4017-compliance-user-stories.md#us-03-inspect-requirements-for-a-node-or-relationship) | For the demo, use the `designer-tab`’s existing node and relationship selection context to show requirements for the selected element. For release, add opt-in relationship support to `detail-panel` and preserve node-only behavior for current extensions. Both views query the same saved report by element ID. Distinguish an unevaluated version from an evaluated element with no applicable requirements. |
| [Other personas US-20 · Publish control results](4017-compliance-user-stories-other-personas.md#us-20-store-control-results-for-the-diagram-and-other-tools) | Write a standard `control-evaluation` decorator for each control checked. Target the exact architecture version, include the control key and requirement URL, and set `applies-to` from the checked elements. Include findings for failed checks. Reserve the type for the sidecar’s Hub writer principal. Use the built-in diagram overlay and decorator endpoints for display and retrieval. Missing controls appear as gaps in the mapping views. |
| [Other personas US-30 · Run through CLI and MCP](4017-compliance-user-stories-other-personas.md#us-30-run-the-same-mapping-through-cli-and-mcp) | Publish `run-mapping` and `get-mapping` manifest commands. The run command accepts an explicit architecture, version, and framework release. The read command retrieves the same structured report shown in the designer, with paging if needed. Use `calm hub ext compliance` and the corresponding `ext_compliance_*` MCP tools. Return distinct errors for unsupported releases, inaccessible targets, and failed runs. |
| [Architect US-04 · Draft a missing control](4017-compliance-user-stories.md#us-04-ask-my-assistant-to-draft-a-missing-control) | Add a `calm-ai` prompt that reads a selected gap and gives the assistant the rule-set version, target scope, and accepted requirement URL. Reuse the control-creation prompt to draft and validate a change. The user reviews and applies it. The mapping sidecar runs without an LLM. |

[Hub extension points](../docs/docs/calm-hub/extension-points.md) · [Control creation prompt](../calm-ai/tools/control-creation.md)

