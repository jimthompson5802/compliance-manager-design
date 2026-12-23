# Open questions for #4017

Unresolved decisions for the [design](4017-proposed-design.md) and [plan](4017-compliance-plan.md). When a question is decided, move its row to **Decided** and update the design or plan in a separate approved change.

## Open

| ID | Question | Why it matters | Options | Blocks | Status |
|---|---|---|---|---|---|
| OQ-05 | Should the report record the **Reuse existing** candidates it considered? | **Reuse existing** reads the latest schema version. A later rerun can differ without an architecture change. | Record candidate schema versions. Accept for MVP. | Phase 1 report format | Open |
| OQ-06 | Should the MVP show a partial-publication marker? | After a failed run the diagram and the report can disagree, with no warning. | A published flag or finding count in the report. Follow-up work. | Phase 3 | Open |
| OQ-07 | Should an independent review of the mappings happen before Phase 2? | The review is now in Phase 6. A change then affects Phases 2 to 5. | Review before Phase 2. Keep in Phase 6. | Phase 2 | Open |
| OQ-08 | How is **Declared** worded so it does not suggest compliance? | The mapper does not check configuration values. | For example "Control declared", with a note in the report. | Phase 2 tab | Open |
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
