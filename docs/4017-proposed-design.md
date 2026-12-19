# CALM Hub compliance extension design

Build a sidecar in `calm-hub-extensions/compliance` for one CALM Hub. The first release uses existing Hub extension points and a reviewed rule set for one pinned FINOS Common Cloud Controls (CCC) catalog release. Each architecture version can have its own STRIDE assessment. Support for selecting among multiple assessments or frameworks is follow-up work.

A **run** starts with one request to map the STRIDE assessment linked to an exact architecture version against the pinned CCC rules. The run includes mapping threats to requirements and CALM controls, saving the report in Hub, and publishing threat findings on the diagram. **Send again** and **Resume publication** continue the same run. Normal report lookup uses the assessment linked to the version on screen. Recovery uses the saved run.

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
    Designer -->|Run mapping or read report for exact version| Proxy
    Proxy -->|Signed caller identity and request| Sidecar
    Sidecar -->|Inspector blocks via proxy| Designer
    Sidecar -->|Fetch exact version| Architectures
    Decorators -->|Return STRIDE assessment| Sidecar
    Sidecar <-->|Read and write reports and publication progress| Decorators
    Sidecar -->|Validate and publish threat decorators| Decorators
    Sidecar -->|Pass validated architecture and assessment| Mapper
    Rules --> Mapper
    Mapper -->|Return findings and coverage| Sidecar
    Decorators -->|Threat decorators for the evaluated version| Threats
    Designer -->|Architect copies a draft request| Assistant
```

## Compliance extension components

| Component | Functionality |
|---|---|
| **`extension.json`** | Declares routes and permission scopes. Registers the resource-targeted run form, the compliance `designer-tab`, and the **Threat findings** decorator view. |
| **HTTP sidecar** | Verifies signed requests and checks the caller’s access to the architecture version and assessment before using service credentials. Resolves the assessment from the exact version and uses the pinned CCC release. Rejects runs with a missing, wrong-version, or ambiguous assessment. Before mapping, validates the assessment against the CALM STRIDE threat-model decorator standard and checks that its flow and affected node and relationship IDs resolve in the selected version. Validates compliance decorator payloads against extension-owned schemas before writing them through Hub’s decorator API, and returns Hub-rendered blocks for report review. |
| **Deterministic mapper** | Starts with each threat and the CALM IDs it names. Uses reviewed threat mappings for the pinned CCC release to select candidate requirements for those elements. For each candidate, checks any applicability conditions before matching controls by `requirement-url` at a permitted scope. Records unmapped threats and requirement gaps. |
| **Versioned framework rules** | Link threats to requirement IDs and names. For each mapping, provide the applicability tests it needs, accepted requirement URLs and recommended controls. Each rule set identifies its framework, catalog release, and version. The MVP ships rules for one pinned CCC release. |
| **Report store** | Saves one `compliance-report` decorator per run on the exact architecture version. Queries Hub by namespace, decorator type, and target. Requires the exact canonical version target in each returned report. Checks Hub writer metadata before matching saved reports to the version’s assessment ID and the pinned CCC release. Returns the most recently saved match by persisted save order, using the report’s Hub decorator ID as a stable tie-breaker. Keeps earlier reports for run recovery and retries. Report selection history is follow-up work. Records the run ID, assessment revision, mapper version, rule-set version, and input digests. Checks caller access and compares the saved assessment revision, input digests, and mapper version with the current ones to identify stale reports. Advance the mapper version when evaluation behavior changes. |

## Design for US-01 through US-05

| Story | Proposed design |
|---|---|
| [US-01 · Run the mapping](4017-compliance-user-stories.md#us-01-run-the-mapping-for-an-architecture-version) | Bind the form to the version on screen. Show the version’s STRIDE assessment and the pinned CCC release. Reject missing, invalid, wrong-version, or ambiguous assessments and unauthorized requests before evaluation or publication. Use Hub’s existing extension audit and request limits. Present a failed run separately from a completed run with zero gaps. |
| [US-02 · Review coverage](4017-compliance-user-stories.md#us-02-review-framework-coverage-in-the-designer) | Show the assessment, flow, and framework release. For each threat, list its affected elements, linked requirements with IDs and names, and matching controls. Distinguish threats with no mapping and show requirement coverage as **Mapped**, **Gap**, or **Not applicable**. If a mapping needs a missing architecture field to decide applicability, show **Undetermined** for that element and identify the field. Open the latest matching report through the authorized read route, even if it is stale or its publication is incomplete. Prompt for a run when no report matches. |
| [US-03 · Inspect an element](4017-compliance-user-stories.md#us-03-inspect-requirements-for-a-node-or-relationship) | Use the designer tab’s resource context to open the report and its selected element context to filter the same report by CALM ID. Include a relationship threat on an endpoint only if the threat also names that node. Show threats with missing framework mappings for the selected element, even when there are no requirement rows. Show **No requirements apply** only when the completed evaluation confirms that outcome. Show a missing report and any undetermined applicability separately. |
| [US-04 · Draft a missing control](4017-compliance-user-stories.md#us-04-ask-my-assistant-to-draft-a-missing-control) | Provide a draft request in the compliance tab for the architect to copy into their existing assistant. Include the threat, affected element, framework requirement, rule-set version, recommended scope, accepted `requirement-url`, configuration and evidence guidance, and the existing control creation tool. For an unmapped threat, give the assistant the context to identify the missing framework link. The architect reviews the draft before applying it. Analysis and review work with AI disabled. |
| [US-05 · See threat findings](4017-compliance-user-stories.md#us-05-see-threat-findings-on-the-architecture-diagram) | Register an independently toggleable **Threat findings** view and map identified threats to amber. Hub’s standard badge details list threat labels and statuses. The compliance tab identifies the assessment and shows publication status for the report. It provides framework-specific requirements, mitigation guidance, control scope, and evidence for a selected element, including when no matching control exists. |

## Decorator storage and validation

Both extension-owned decorator types target the exact architecture version in Hub.

| Decorator type | Purpose | Contents |
|---|---|---|
| `compliance-threat-finding` | One current diagram finding per threat on that version. | The top-level `applies-to` lists the node and relationship IDs named by the threat. The payload identifies the source STRIDE assessment and threat and includes the threat label and finding status. The overlay shows `identified` findings in amber and hides `retired` findings. |
| `compliance-report` | One saved mapping result per run. The Compliance tab reads it, and publication recovery uses it to resume the run. | The payload contains the run ID, source assessment ID and revision, flow, pinned CCC release, mapper and rule-set versions, and input digests. Findings are grouped by threat and include its label and affected CALM IDs. For each affected element, the report records missing framework mappings or the requirement ID and name, applied rule and matched architecture signals, coverage outcome, and any matching CALM controls. An **Undetermined** result names the missing architecture field. |

Use a writable CALM Hub deployment. Reserve `compliance-threat-finding` and `compliance-report` in Hub configuration for the Compliance Manager service principal. Give the principal namespace write access where it publishes. The extension validates the payloads it writes. Save each report once per run and leave it unchanged. Keep publication progress in a separate, unreserved decorator so updates keep the same Hub ID and do not create a revision. Use existing Hub configuration and APIs for the MVP.

Require Hub-owned `createdBy` and `updatedBy` to match the configured service principal before using a report or progress record. This also applies to reports created before the reservation. Reject records with missing writer metadata as unverified. Ignore progress created by another principal. If Hub identifies progress as service-created and another principal updated it, show a recovery error for the affected version. Block resume and new runs for that version while the affected progress is unresolved. A namespace writer can still disrupt recovery by altering unreserved progress. Writer checks detect changes to records the sidecar can still identify.

Verify that representative reports fit Hub’s 1 MiB per-decorator limit and that Hub’s decorator read permissions suit the report contents. If the extension moves beyond the MVP, consider adding the compliance schemas to CALM Hub so it can enforce schema validation on writes from any client.

[Hub decorator writes, validation, and storage limits](../../wt/4017-compliance-manager/docs/docs/calm-hub/mcp-and-api.md#decorator-write-rules)

## Report display

Save the full report as one decorator. The Compliance tab loads the report summary, publication status, and recovery controls first. A [Hub paged table](../../wt/4017-compliance-manager/docs/docs/calm-hub/extension-blocks.md#load-a-table-one-page-at-a-time) loads one page of findings at a time. If a page fails to load, Hub offers a retry and the summary and recovery controls stay available.

The read-only page route uses the same report lookup and access checks as the tab, including priority for unfinished publication. Filter by the selected node or relationship before paging. After a successful run or resume, refresh the summary and findings. Keep the tab, page, Run, and Resume replies within the [Hub proxy response limit](../../wt/4017-compliance-manager/docs/docs/calm-hub/index.md#extensions), which defaults to 1 MiB and applies independently of the decorator size limit.

## Threat publication and recovery

Publish one derived decorator per threat. Target the exact architecture version, reference the source assessment and threat, and copy that threat’s affected CALM IDs into the top-level `applies-to`. Publish findings even when the architecture has no declared controls or the framework has no mapping for a threat.

Publish shared findings from the single assessment for each architecture version. Reopening a report is read-only. When an authorized rerun publishes updated findings, reconcile by stable threat identity and exact architecture version. Keep one current record per threat. Use the current Hub record ID to update a changed finding and skip unchanged findings. For a retained threat, replace `applies-to` with its current IDs. For a resolved or removed threat, update its status to `retired`, which the view hides. Hub gives a reserved update a new record ID, retains the prior revision, and supplies only the current revision to the diagram. Routine retirement uses namespace write access. Permanent deletion requires `global_admin`.

Run one active Compliance Manager sidecar per Hub for the MVP, including during deployment handover. Serialize runs and publication by exact architecture version. Read the saved progress under that guard before accepting new work, including after a restart. An unfinished publication blocks a fresh run for its version. Other versions can proceed independently.

Use the **Run compliance mapping** form’s `submission` as the run ID within the checked namespace and exact architecture version. **Send again** keeps that ID. Check for the original run before mapping or writing. Keep **Resume publication** bound to the original run ID, even though its form has a separate `submission`. Keep publication progress in a compact Hub decorator for the run. After mapping succeeds and the serialized report passes the size check, record publication intent with the run ID before creating the report. Save the report with the same run ID, then link its Hub decorator ID from progress before writing findings. If the sidecar stops after Hub saves the report and before it records the link, find the report by exact version and run ID and record the link. If the sidecar can confirm that the report was never saved, close the run as failed before any finding writes and allow a fresh run.

On resume, recheck read access to the exact version and saved report and require write access to the namespace. Verify the progress and its saved report against the writer rule. Require the exact canonical version target in both records and match the report to the original run ID before reconciling accepted writes. Apply the same checks when following a saved report ID and when finding a report by run ID after a missing link. Resume uses the saved report if the original assessment was replaced, removed, or is now ambiguous. Before retrying a create with an uncertain outcome, look for the original record by run ID or stable threat identity as appropriate. If the outcome is still unknown, keep publication incomplete and preserve the details needed to reconcile the write. Mark publication complete only after confirming all intended changes. A retry of a completed run returns its existing result without writing findings.

Use Hub’s existing decorator view and refresh behavior. The diagram reflects accepted writes and can show partial findings during publication or after an interruption. The Compliance tab uses verified progress and its matching report reference to show **Publishing findings**, **Publication incomplete**, or **Published** for that report. The first two states warn that the diagram may show partial results. Show **Stale** independently of publication status. A report can be both **Published** and **Stale**. Before resolving the current assessment, check for verified unfinished progress on the exact version. If it exists, show the saved report when available and offer authorized writers **Resume publication** for an interrupted run. Explain when the saved report no longer represents the current assessment state. Once the run finishes, use the current assessment for normal report lookup and fresh runs. After publication completes, the next diagram refresh shows the complete set.

For Submit Payment with no declared controls, the Mobile App → API Gateway relationship shows replay, tampering, and flooding. API Gateway shows replay and flooding, and Payments DB shows card data exposure. Verify that reopening restores the findings, a retry counts each finding once, and removing a threat or affected ID clears the corresponding result.

Publishing [control evaluation decorators](4017-compliance-user-stories-other-personas.md#us-20-store-control-results-for-the-diagram-and-other-tools) is follow-up work.

### Report size and write failures

Before saving publication intent, measure the complete serialized report decorator in UTF-8. If it exceeds Hub’s 1 MiB limit, show the size error and allow a fresh run. The failed run creates no progress record and makes no finding writes.

If Hub rejects a write to save publication intent or the report, explain that the report could not be saved and leave the diagram unchanged. Confirm that the report is absent and close any saved intent as failed. If Hub also rejects the update that closes the intent, use the saved run ID to reconcile it on the next authorized attempt to run mapping. Close the failed intent before allowing the fresh run.

If publication stops after Hub saves the report, acknowledge the form with HTTP `200` and explain that the report was saved and publication is incomplete. Hub refreshes the tab so the caller can use **Resume publication** after the write problem is resolved. If the form reply times out, **Send again** checks the same run and acknowledges its saved report once the outcome is known. If the original request is still active or the report save outcome is unknown, preserve the retry path and do not start another run or acknowledge an unconfirmed save. Keep the report available. Use the saved run ID to find it if Hub rejected the report link. While the sidecar is inactive for that run and saved progress is unfinished, show **Publication incomplete** with the partial-results warning, including after a restart or a rejected completion update. Show **Published** only after Hub accepts the completion update. An authorized writer resumes the same run after writes are available again and reconciles accepted writes before making any remaining changes.

The MVP requires a writable Hub build with the storage layout from ADR 0020. MongoDB stores each decorator and revision in its own document. Its 16 MB limit applies per document. Hub enforces a 1 MiB limit per decorator and returns `413` when the decorator JSON exceeds it. A `global_admin` can delete histories to manage storage growth. Each deletion removes the current record and all its revisions. Preserve the report and progress for every unfinished run. [Hub ADR 0020](../../wt/4017-compliance-manager/calm-hub/decisions/0020-decorator-storage-one-document-per-decorator.md#consequences)

### Longer-term publication changes

Multiple active sidecars or overlapping deployment handovers would require Hub-backed or shared coordination for each architecture version. It must prevent writes from an instance after it loses ownership, including writes already in flight, and make creates safe to retry across instances. If a future release lets a new run supersede an unfinished one, persist which run owns publication and reject writes and completion updates from older runs. The MVP can defer both changes because one active sidecar finishes a version's publication before starting another run for it.

[Hub selection context](../../wt/4017-compliance-manager/docs/docs/calm-hub/extension-points.md#context) · [Hub decorator views](https://calm.finos.org/calm-hub/calm-hub-decorator-views/)
