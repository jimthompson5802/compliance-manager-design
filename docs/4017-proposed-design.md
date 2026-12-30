# CALM Hub compliance extension design

Build a sidecar in `calm-hub-extensions/compliance` for one CALM Hub. It uses existing Hub extension points and a reviewed rule set, stored in Hub, for one pinned FINOS Common Cloud Controls (CCC) catalog release. Each architecture version has one STRIDE assessment. Support for several assessments or frameworks is follow-up work.

A **run** maps the STRIDE assessment linked to an exact architecture version against the pinned rules and the control requirement schemas in Hub. It saves a report and publishes one threat finding per threat.

[Issue #4017](https://github.com/finos/architecture-as-code/issues/4017) · [Architect stories](4017-compliance-user-stories.md) · [Potential CALM Hub UI updates](potential-update-calm-hub-ui.md)

Unresolved decisions are in the [open questions](4017-open-questions.md).

## Integration with CALM Hub

```mermaid
flowchart TB
    Assistant["CALM AI Assistant (set up with calm init-ai)"]

    subgraph Hub["Existing CALM Hub"]
        Registry["Extension registry"]
        Designer["Designer run form and compliance tab"]
        Proxy["Extension proxy"]
        Architectures["Architecture version API"]
        Controls["Control requirement schemas"]
        Decorators["Decorator API and store"]
        Threats["Threat findings overlay"]
    end

    subgraph Compliance["Compliance extension"]
        Manifest["extension.json"]
        Sidecar["HTTP sidecar"]
        Mapper["Threat-driven mapper"]
    end

    Manifest -->|Hub loads at startup| Registry
    Registry -->|Registers form and tab| Designer
    Registry -->|Registers decorator view| Threats
    Designer -->|Run or read report for exact version| Proxy
    Proxy -->|Signed caller identity and request| Sidecar
    Sidecar -->|Inspector blocks via proxy| Designer
    Sidecar -->|Fetch exact version| Architectures
    Sidecar -->|Read requirement schemas and CCC IDs| Controls
    Decorators -->|Return STRIDE assessment and reviewed rule set| Sidecar
    Sidecar <-->|Read and write reports and findings| Decorators
    Sidecar -->|Pass architecture, assessment, rule set, requirement schemas| Mapper
    Mapper -->|Return outcomes| Sidecar
    Decorators -->|Threat decorators for the version| Threats
    Designer -->|Architect copies a draft request| Assistant
```

### Local demo browser proxy

For the local demo, start Hub in `proxy-auth` with the setup script. In Terminal 2, run
`npm run demo-browser-proxy --workspace calm-hub-extensions/compliance` from the architecture-as-code
repository root. This runs `calm-hub-extensions/compliance/demo-browser-proxy.mjs`.
Open `http://127.0.0.1:8081`. The loopback proxy forwards browser traffic to Hub on port `8080`
and supplies `Remote-User: compliance-writer`. Hub's extension proxy then signs the requests it
forwards to the sidecar.

## Compliance extension components

| Component | Functionality |
|---|---|
| **`extension.json`** | Declares routes and permission scopes. Registers the run form, the compliance `designer-tab`, and the **Threat findings** decorator view. |
| **HTTP sidecar** | Reads control requirement schemas from the configured Hub domains. The default domain is `demo-common-cloud-controls`. Verifies signed requests and checks the caller's access to the version and assessment before using service credentials. The credentials belong to a service account with `write` on the namespace and `read` on the configured control domains. Its principal name is the writer of the reserved report and finding types. Reads the current rule set from Hub at run time, validates it, and fails the run with no writes if it is missing, invalid or from another writer. Resolves the assessment from the exact version. Rejects a missing, wrong-version or ambiguous assessment. Validates the assessment against the CALM STRIDE threat-model decorator standard and checks that its flow and affected IDs resolve in the version. Validates each decorator against the base decorator definition and each `data` object against extension-owned schemas. Returns Hub-rendered blocks. |
| **Deterministic mapper** | Starts with each threat and the CALM IDs it names. Uses the rule set to select candidate requirements. For each element, returns **Declared**, **Reuse existing**, **Define new**, **Unmapped** or **Undetermined**. |
| **Versioned CCC rules** | Link each threat to CCC objectives and requirement IDs. For each requirement, give the recommended scope, any applicability condition, an optional preferred schema URL used to guide drafts, and guidance for configuration, evidence and drafting. A rule does not fix which schema satisfies it. Each rule set identifies its framework, catalog release and version. The rules are stored in Hub as a `compliance-rule-set` decorator. They are not bundled in the image. |
| **Report store** | Saves one `compliance-report` per run on the exact version. Returns the most recently saved report that matches the version's assessment and the pinned release. |

## Outcome rules

The mapper checks applicability first, then controls.

| Outcome | Rule |
|---|---|
| **Declared** | The element has a control whose requirement URL resolves to a Hub schema version that declares the rule's CCC requirement ID in `framework-mappings`, at a permitted scope. The exact version the architecture references is read. |
| **Reuse existing** | Not declared, but the latest version of some control in a configured domain declares that ID. |
| **Define new** | Not declared, and no control in a configured domain declares that ID. |
| **Unmapped** | The threat has no mapping in the pinned rule set. It stays visible. |
| **Undetermined** | The rule's applicability condition needs a field that the element lacks. The report names the field. It stays visible when another element has a matching control. |

If an element does not meet an applicability condition, the requirement is **Not applicable** for it.

When a threat has no reviewed mapping, the analysis completes and reports **Unmapped**. The architect can use an existing project issue or support channel to share the assessment reference, threat ID, and affected element IDs with the rule-set maintainer. The maintainer checks the threat against the pinned CCC catalog. If a requirement fits, the maintainer adds and tests the mapping, obtains approval from the rule-set reviewer, and releases a new rule-set version. The architect can rerun the analysis once that version is available. If no requirement fits, the threat remains **Unmapped** for manual assessment.

**Mapping chain.** The mapper matches each existing assessment classification by its exact scheme and value. A match selects reviewed CCC threats and control objectives. The rule set lists which requirements to evaluate for each objective. The mapper checks those requirements against the element scope, type, and metadata. For example, `STRIDE / information-disclosure` selects both encryption objectives, and the mapper checks the conditions for each.

The **rule-set reviewer** approves the rule set before release. For each selected objective, the reviewer chooses requirements and records why others were skipped. The reviewer's principal is the only writer of the rule-set decorator. The report states that it covers the reviewed subset and that TLP applicability is not evaluated.

**Limitation: TLP.** Each CCC requirement applies at some Traffic Light Protocol (TLP) levels. The MVP does not evaluate this, so a report can list a requirement that does not apply at an element's level. A production roll-out must account for TLP. The rule set records the reviewed subset of the CCC catalog for each mapped classification.

**Trust.** Matching by CCC ID means the result depends on the schemas in Hub. Anyone with Hub write access can publish a schema that claims a CCC ID. Only writers of a configured domain can publish schemas that the extension trusts. The report records the matched schema URL, domain, control and version for each element, so a reviewer can check what satisfied each requirement. An approval step for the schemas that a run trusts is follow-up work.

**Risk.** Hub stores and returns a `framework-mappings` field in a requirement schema unchanged, including in a new version. This was tested on a standalone Hub (NitriteDB) and on a MongoDB-backed Hub. The Phase 0 environment script repeats the check.

## Demo control schemas

The demo requirement schemas live in `calm-hub-extensions/compliance/fixtures`. A setup script publishes them to the `demo-common-cloud-controls` domain. They are not added to `calm-hub/mongo`, so Hub's own seed data and release stay unchanged.

## Design for US-01 through US-06

| Story | Proposed design |
|---|---|
| US-01 · Run | Bind the form to the version on screen. Show its assessment and the CCC release. Reject invalid or unauthorized requests before evaluation or writes. Show a failed run separately from a completed run with zero gaps. |
| US-02 · Review | List by threat: elements, requirements with IDs and names, and an outcome per element. The tab shows the stored outcome **Declared** as "Control declared", with a note that configuration values are not checked. **Declared** and **Reuse existing** show the matching Hub schema URLs. **Reuse existing** also shows the scope and configuration and evidence guidance. **Define new** shows the objective and what the control must achieve. **Undetermined** names the missing field. Prompt for a run when no report matches. |
| US-03 · Inspect | Use the tab's resource and selected-element context to filter the same report by CALM ID. A relationship threat appears on an endpoint only if it names that node. Show unmapped threats without requirement rows. Show **No requirements apply** only for a confirmed outcome. |
| US-04 · Reuse draft | The extension does not call an assistant. The tab gives a copyable request, which the architect runs in the CALM AI Assistant (set up with `calm init-ai`). The request with the threat, element, requirement, rule-set version, scope, `requirement-url`, and guidance. It points the CALM AI Assistant to the control creation tool. |
| US-05 · New draft | The tab gives a copyable request for the CALM AI Assistant with the threat, element, objective, intended mitigation, and why no Hub schema fits. It asks for a requirement schema that declares the CCC requirement ID in `framework-mappings`, and a configuration, labelled as a proposal. The architect publishes with the CALM AI Assistant and existing Hub tools. |
| US-06 · Badges | Register an independently toggleable **Threat findings** view. Map `identified` to amber and hide `retired`. Hub's standard badge details list labels and statuses. |

## Decorator storage and validation

The report and finding types target the exact architecture version. The rule-set type uses a fixed path target (see below).

| Decorator type | Purpose | Contents |
|---|---|---|
| `compliance-threat-finding` | One current diagram finding per threat. | Top-level `applies-to` lists the IDs the threat names. The payload identifies the source assessment and threat, and has the label and status. |
| `compliance-rule-set` | The current reviewed rule set. The sidecar reads it at run time. | The Phase 1 rule-set content. |
| `compliance-report` | One saved result per run. The tab reads it. | Run ID, assessment ID and revision, flow, CCC release, mapper and rule-set versions, and the rule-set content hash. Findings by threat with affected IDs. For each element, the requirement, rule, outcome, any matching control, the matched Hub schema URLs, guidance, and any missing field. |

| Envelope field | `compliance-report` | `compliance-threat-finding` | `compliance-rule-set` |
|---|---|---|---|
| `$schema` | Base decorator definition (`…/meta/decorators.json#/defs/decorator`), so Hub checks the envelope | Same | Same |
| `unique-id` | The run ID | `<assessmentId>:<threatId>` | The rule-set version, such as `0.1.0` |
| `type` | `compliance-report` | `compliance-threat-finding` | `compliance-rule-set` |
| `target` | The exact version, as `/api/calm/namespaces/{ns}/architectures/{id}/versions/{x-y-z}` | Same | The fixed path `/compliance/rule-sets/ccc-core`, which is not an architecture |
| `target-type` | `["architecture"]` | `["architecture"]` | `["architecture"]`, because Hub accepts no other value |
| `applies-to` | Not set, so it applies to the whole version | The CALM IDs that the threat names, replaced on every upsert | `["rule-set"]`, a placeholder that the base definition requires |
| `data` | The report, the run ID and the rule-set content hash | Assessment ID and revision, threat ID, label, status | The Phase 1 rule-set content |

Hub gives each decorator a numeric record ID that is separate from `unique-id`. Hub does not check that `unique-id` is unique. An update of a reserved type stores a new decorator with a new numeric ID and supersedes the old one. Once per run, the sidecar lists the current IDs for the type and the version target, reads each one, keeps those whose `target` equals the exact version, and maps the threat ID in `data` to the numeric ID. The version query also returns architecture-level decorators. The sidecar sends none of the Hub-owned fields (`creationDateTime`, `createdBy`, `updateDateTime`, `updatedBy`, `supersededDateTime`, `supersedes`, `supersededBy`). Hub refuses them with `400`.

**Rule-set decorator.** Hub's read query allows only `A-Za-z0-9_/.-` in `target`, so the sidecar and the publish step reject any other character. The sidecar uses the newest saved record of the type and target, and requires its writer to be the reviewer's principal. The report records the SHA-256 hash of the content it read.

This is a workaround for a Hub limit. Hub attaches a decorator only to an architecture. Tests on a local Hub in `proxy-auth` showed that it accepts a free-form `target` when `target-type` is `["architecture"]`, and refuses `namespace` and custom target types. A version-less architecture target is accepted, but it also shows in that architecture's version views, so the fixed path is used. A target with `:` is saved but cannot be read back by `target`. A decorator target type for non-architecture documents is a CALM Hub enhancement. Raise it with the CALM Hub project. Changes to CALM Hub are out of scope for this work.

Use a writable Hub with the storage layout from ADR 0020. Reserve the report and finding types in Hub configuration for the Compliance Manager service principal, and reserve the rule-set type for the reviewer's principal, and give it namespace write access and read access to the configured control domains. Require Hub's `createdBy` and `updatedBy` to match that principal before using a report, including reports created before the reservation. Validate payloads before writing. Check that a serialized report is at most 1 MiB.

### Compliance report format

Use versioned JSON for the mapper result and define its JSON Schema in Phase 1. Start the report format at version `1`. The offline runner prints it as indented JSON. The mapper result contains no run ID or timestamp. In Phase 2, `payload-schemas.ts` reuses the report schema and requires a run ID and the rule-set content hash on the stored `compliance-report` payload.

Increase the report format version for breaking changes to the stored contract, such as renaming a field or adding a required field. The mapper and rule-set versions track changes independently.

| Level | Contents |
|---|---|
| Report | Report format version, assessment ID and revision, flow ID, pinned CCC release, mapper and rule-set versions, and notes that the report covers the reviewed subset, does not evaluate TLP applicability, and does not check configuration values. The stored outcome value stays `Declared`. Only the tab label changes. |
| Threat | Stable threat ID and the exact CALM IDs of its affected nodes and relationships. Keep an element entry for an unmapped threat, with the **Unmapped** outcome and no requirement rows. |
| Requirement result | Rule ID, CCC objective and requirement IDs and names, outcome, recommended scope, and guidance. Include matched signals, controls, and schema URLs where available. For **Undetermined**, name the missing field. |

Keep findings in a deterministic order by threat, with stable ordering for elements, requirements, and evidence. The Compliance tab filters by exact CALM ID before paging. Measure the UTF-8 size of the serialized payload sent to Hub, including the run ID, for the 1 MiB check.

## Report display

The tab loads the summary first. A [Hub paged table](../../wt/4017-compliance-manager/docs/docs/calm-hub/extension-blocks.md#load-a-table-one-page-at-a-time) loads one page of findings at a time. If a page fails, Hub offers a retry and the summary stays visible. The read-only page route uses the same lookup and access checks as the tab and filters by selected element before paging. Keep every reply within the Hub proxy response limit (default 1 MiB).

## Publication

Run one active sidecar per Hub. Work on one exact version one at a time, with an in-process lock.

1. Validate the inputs and map. Check the report size.
2. Save the report.
3. Upsert findings by threat and version: create new ones, update changed ones, and set removed threats to `retired`. For a retained threat, replace `applies-to` with its current IDs.

A failure before the report is saved writes nothing. A failure after it leaves the report and some findings in place. The caller sees an error and reruns. A rerun saves a new report and repeats the upserts, so it fixes any partial state and never creates duplicate findings. The tab shows no warning for a partly published run. Hub gives a reserved update a new record ID and keeps the earlier revision. Routine retirement needs namespace write access. Permanent deletion needs `global_admin`.

The diagram can show a mix of old and new findings during publication and after a failed run. The next refresh after a successful run shows the full set.

## Storage

The MVP needs a writable Hub with ADR 0020. Hub limits each decorator to 1 MiB and returns `413` above it. Each run adds a report, and each changed finding adds a revision, so the namespace grows over time. A `global_admin` can delete histories. Each deletion removes the current record and all its revisions.

## Follow-up work

- Resume and recovery of interrupted runs, **Published** and **Stale** states, and a check that shows when findings differ from the report.
- Several sidecars or several assessments per version.
- Report history and a report picker.
- [Control evaluation decorators](4017-compliance-user-stories-other-personas.md#us-20-store-control-results-for-the-diagram-and-other-tools).
- Hub-side schema validation of compliance decorators.
