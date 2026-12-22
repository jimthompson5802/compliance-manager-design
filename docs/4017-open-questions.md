# Open questions for #4017

Unresolved decisions for the [design](4017-proposed-design.md) and [plan](4017-compliance-plan.md). When a question is decided, move its row to **Decided** and update the design or plan in a separate approved change.

## Open

| ID | Question | Why it matters | Options | Blocks | Status |
|---|---|---|---|---|---|
| OQ-01 | How does the sidecar get the rule set at run time? | Design and plan do not say. A report names only the rule-set version. | Bundle in the Docker image (rejected). Store in Hub (remaining option). | Phase 2 | Open |
| OQ-02 | Can a rule-set decorator use a non-architecture `target`? | Hub UI reads only the architecture form of `target`. | Free-form target string (untested). Version-less architecture target (documented). | OQ-01 | Open |
| OQ-03 | What does a report record to identify the rules it used? | Same version string can point at different rules after an edit. | Version only. Content hash. Pinned Hub revision. Full rule set. | Phase 1 report format, Phase 2 | Open |
| OQ-04 | Who may publish the rule set, and how is the reviewer's approval shown? | Whoever writes it changes what "Declared" means. | Reserve a decorator type for the reviewer's principal. | OQ-01 | Open |
| OQ-05 | Should the report record the **Reuse existing** candidates it considered? | **Reuse existing** reads the latest schema version. A later rerun can differ without an architecture change. | Record candidate schema versions. Accept for MVP. | Phase 1 report format | Open |
| OQ-06 | Should the MVP show a partial-publication marker? | After a failed run the diagram and the report can disagree, with no warning. | A published flag or finding count in the report. Follow-up work. | Phase 3 | Open |
| OQ-07 | Should an independent review of the mappings happen before Phase 2? | The review is now in Phase 6. A change then affects Phases 2 to 5. | Review before Phase 2. Keep in Phase 6. | Phase 2 | Open |
| OQ-08 | How is **Declared** worded so it does not suggest compliance? | The mapper does not check configuration values. | For example "Control declared", with a note in the report. | Phase 2 tab | Open |
| OQ-09 | Is write access to a control domain a privileged role? Where is it documented? | Anyone with write access can publish a schema that claims a CCC ID. | Operator documentation in Phase 6. | Phase 6 | Open |
| OQ-10 | What limit on stored reports does the MVP need? | Reports grow the namespace. Only a `global_admin` can delete them. | Keep the last N reports. Manual cleanup. | Phase 6 | Open |

## Notes

| Note | Source |
|---|---|
| `0.1.0.rule-set.json` is 12,106 bytes, about 1.2% of the 1 MiB decorator limit. A rule set that covers most of CCC may be much larger (estimate, not measured). | Measured |
| Hub checks that `target` and `target-type` are arrays of strings. It does not appear to check their content. | From reading Hub docs and code. Not tested. |
| A read matches `target` as an exact string. A version target also returns the decorators of its architecture with no version. | Hub docs (`mcp-and-api.md`) |

## Decided

| ID | Decision | Date |
|---|---|---|
| OQ-01 (part) | Do not bundle the rule set in the Docker image. | 2026-12-22 |
