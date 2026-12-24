# Open questions for #4017

Unresolved decisions for the [design](4017-proposed-design.md) and [plan](4017-compliance-plan.md). When a question is decided, move its row to **Decided** and update the design or plan in a separate approved change.

## Open

| ID | Question | Why it matters | Options | Blocks | Status |
|---|---|---|---|---|---|
| OQ-06 | Should the MVP show a partial-publication marker? | After a failed run the diagram and the report can disagree, with no warning. | A published flag or finding count in the report. Follow-up work. | Phase 3 | Open |
| OQ-09 | Is write access to a control domain a privileged role? Where is it documented? | Anyone with write access can publish a schema that claims a CCC ID. | Operator documentation in Phase 6. | Phase 6 | Open |
| OQ-10 | What limit on stored reports does the MVP need? | Reports grow the namespace. Only a `global_admin` can delete them. | Keep the last N reports. Manual cleanup. | Phase 6 | Open |
| OQ-11 | Should the CALM Hub project add a decorator target type for documents that are not architectures? | The rule-set decorator uses a fixed path target with `target-type: ["architecture"]`. Hub refuses other target types (tested 2026-12-23). | Raise a CALM Hub enhancement request. Keep the workaround. | Follow-up only. Not in scope for #4017. | Open |
| OQ-12 | How should the `calm workspace` capability work with the compliance extension? | A workspace groups related CALM documents and pushes them to Hub as one set. The sidecar reads only from Hub, so it cannot analyze changes that are not pushed. A pushed `-SNAPSHOT` version can change content, so a saved report can become stale. `bump` rewrites the `requirement-url` references that decide **Declared** and **Reuse existing**. The workspace docs list no decorator document type, so a STRIDE assessment is outside a workspace today. | (a) Document "push, then run the analysis" for the MVP. (b) Add a CLI command that analyzes the tracked documents before a push. (c) Scope a run and its report to a Hub workspace, if [#3856](https://github.com/finos/architecture-as-code/issues/3856) is accepted. | Not the MVP. Affects Phase 6 docs and US-30. | Open |
| OQ-13 | How should the extension support other control frameworks, such as PCI DSS or NIST CSF, and how does a user select a framework and a release? | The MVP supports one framework: CCC Core `v2026.11`. The rule set is one decorator at a fixed path named for CCC, and the offline runner reads only `FINOS CCC` entries in `framework-mappings`. CCC links threats to objectives. A framework with no threat catalog needs another link from a threat to a requirement. The run form, the report lookup and the tab have no framework choice. Each framework and release needs a rule-set owner. | (a) One framework for each Hub instance, set by configuration. (b) Several rule sets in Hub, one for each framework and release. The run form selects one, and each report records it. (c) First define a framework-neutral rule-set format, then add the selector. Pick the second framework before choosing. | Follow-up after MVP-1. Shapes the rule-set format and the report key. | Open |

## Notes

| Note | Source |
|---|---|
| `0.1.0.rule-set.json` is 12,106 bytes, about 1.2% of the 1 MiB decorator limit. A rule set that covers most of CCC may be much larger (estimate, not measured). | Measured |
| Hub checks that `target` and `target-type` are arrays of strings. It does not appear to check their content. | From reading Hub docs and code. Not tested. |
| A read matches `target` as an exact string. A version target also returns the decorators of its architecture with no version. | Hub docs (`mcp-and-api.md`) |
| Workspace commands (`init`, `check`, `bump`, `push`) and `-SNAPSHOT` versions are described for OQ-12. Hub does not store workspaces yet. | `docs/docs/calm-cli/workspace.md` in architecture-as-code. Proposal [#3856](https://github.com/finos/architecture-as-code/issues/3856), open on 2026-12-24 |
| OQ-13 started from a #4017 review comment. It asked how adopters select newer catalog and mapping versions by configuration, while earlier assessments keep their version. MVP-1 pins one CCC release. | #4017 review thread. MVP-1 scope comment, "Design for extending supported Frameworks beyond CCC". |

## Decided

| ID | Decision | Date |
|---|---|---|
| OQ-01 | Store the rule set in Hub as a `compliance-rule-set` decorator. The sidecar reads it at run time. Do not bundle it in the Docker image. | 2026-12-22 |
| OQ-02 | Use a free-form, path-like `target` such as `/compliance/rule-sets/ccc-core` with `target-type: ["architecture"]` and a placeholder `applies-to`. Hub rejects other target types. The read query allows only `A-Za-z0-9_/.-`, so validate the target against that set. Not tested: Hub UI and a reserved type with this target (check in Phase 2). | 2026-12-23 |
| OQ-03 | The report records the rule-set version and a content hash. | 2026-12-23 |
| OQ-04 | Reserve `compliance-rule-set` for the reviewer's principal, as for the report and finding types. If the Phase 2 check of a reserved type fails, ask for a Hub change. | 2026-12-23 |
| OQ-05 | Accept for the MVP. The report does not record the **Reuse existing** candidates. Document in Phase 6 that a later rerun can differ when a schema changes. | 2026-12-23 |
| OQ-07 | Keep the independent review of the mappings in Phase 6. The MVP does not need it before Phase 2. Jim Thompson remains the MVP rule-set reviewer. | 2026-12-23 |
| OQ-08 | Label the outcome "Control declared". The tab and the report note that configuration values are not checked. | 2026-12-23 |
