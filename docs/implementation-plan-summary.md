# Summary of the #4017 compliance plan phases

The plan covers US-01 to US-06 in `calm-hub-extensions/compliance`. It stores reports and findings through Hub's decorator API. Full detail: [4017-compliance-plan.md](4017-compliance-plan.md).

| Phase | Status | Work | Deliverable |
|---|---|---|---|
| **0. Agree on the MVP and fixtures** | Done | Name the owner and pin the CCC release (`core/core/v2026.11`). Prepare the demo architectures, assessments and control requirement schemas in Hub. Prepare fixtures for each outcome. Set up the package, lint and coverage. Build a local test environment. | `setup-demo-hub` script, one merged requirement fixture set, fixtures with expected results, and the renamed `@finos/calm-hub-compliance` package. |
| **1. Mapper and rule set** (US-02) | Done | Define an immutable rule-set format. The rule-set reviewer picks the CCC threats, objectives and requirements, and lists skipped requirements with reasons. Build a pure mapper that returns one of six outcomes per element: Declared, Reuse existing, Define new, Unmapped, Undetermined, Not applicable. Remove the old demo model. | Approved rule set `0.1.0`, `src/mapper.ts`, the version 1 report JSON Schema, an offline runner and a rule-set draft script. |
| **2. Thin end-to-end slice** (US-01, US-06) | Next | Scaffold the sidecar from `c4`. Verify the signed Hub assertion. Add a **Run compliance analysis** form. Reserve the `compliance-report` and `compliance-threat-finding` decorator types. Add a basic **Compliance** tab and diagram badges. | A working sidecar with a Dockerfile and `extension.json`. One run on Submit Payment that shows badges on the diagram. Not for a shared Hub. |
| **3. Harden the run and publication** | Planned | Add input checks with clear errors. Bind the assertion to the request. Check writer metadata. Enforce the 1 MiB size limit. Add a lock for each version. Retire findings for removed threats. | Hardened `identity.ts`, `run.ts`, `report.ts` and `findings.ts`, plus `src/lock.ts`. Verified refusals for read-only, denied and non-reserved writers. |
| **4. Complete the Compliance tab** (US-02, US-03) | Planned | Add a paged table with a stable order. Filter by the selected CALM element. Show the detail for each outcome. Keep the summary visible and allow a retry when a page fails. | `src/page.ts` (paged read route) and an updated tab with filter, outcome detail and retry. |
| **5. Draft a control from the tab** (US-04, US-05) | Planned | Generate a request for the assistant. For **Reuse existing**, it asks for a control that uses an existing Hub schema. For **Define new**, it asks for a new requirement schema, labelled as a proposal. | `src/drafts.ts` and draft actions in the tab. A rerun shows **Declared** after a draft is applied. |
| **6. Packaging and release readiness** | Planned | Write the operator and install docs. Test on a fresh Hub. Measure report size and namespace growth. Document the production service account in the `secure` profile. Have someone other than the rule-set reviewer check the rule set. Address TLP applicability. | README and `docs/docs/` updates. A release-readiness review with storage measurements. |

## Notes

- **Order of work:** Phases 0 and 1 are complete. Phase 2 is the next work.
- **Do not deploy early:** The phase 2 slice must not go to a shared Hub. It writes before the size and writer checks of phase 3 exist.
- **Open risk:** The MVP does not evaluate TLP applicability. A production roll-out must account for it. Phase 6 covers this.
