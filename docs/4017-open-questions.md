# Open questions for #4017

Unresolved decisions for the [design](4017-proposed-design.md) and [plan](4017-compliance-plan.md). When a question is decided, move its row to **Decided** and update the design or plan in a separate approved change.

## Open

| ID | Question | Why it matters | Options | Blocks | Status |
|---|---|---|---|---|---|
| OQ-06 | Should the MVP show a partial-publication marker? | After a failed run the diagram and the report can disagree, with no warning. | A published flag or finding count in the report. Follow-up work. | Phase 3 | Open |
| OQ-09 | Is write access to a control domain a privileged role? Where is it documented? | Anyone with write access can publish a schema that claims a CCC ID. | Operator documentation in Phase 6. | Phase 6 | Open |
| OQ-10 | What limit on stored reports does the MVP need? | Reports grow the namespace. Only a `global_admin` can delete them. | Keep the last N reports. Manual cleanup. | Phase 6 | Open |
| OQ-11 | Should the CALM Hub project add a decorator target type for documents that are not architectures? | The rule-set decorator uses a fixed path target with `target-type: ["architecture"]`. Hub refuses other target types (tested 2026-12-23). | Raise a CALM Hub enhancement request. Keep the workaround. | Follow-up only. Not in scope for #4017. | Open |

## Notes

| Note | Source |
|---|---|
| `0.1.0.rule-set.json` is 12,106 bytes, about 1.2% of the 1 MiB decorator limit. A rule set that covers most of CCC may be much larger (estimate, not measured). | Measured |
| Hub checks that `target` and `target-type` are arrays of strings. It does not appear to check their content. | From reading Hub docs and code. Not tested. |
| A read matches `target` as an exact string. A version target also returns the decorators of its architecture with no version. | Hub docs (`mcp-and-api.md`) |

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
