# Presentations

| Deck | Audience | Covers |
| --- | --- | --- |
| [mvp-1-overview.pptx](mvp-1-overview.pptx) | CALM maintainers | Phases 0 to 2, how the rule set parts fit together, one worked example, MVP-1 scope, user stories, plan progress, open questions, the request to continue past MVP-1, and an appendix that traces one rule set mapping (STRIDE tampering) through the file |

The `.pptx` file is the source of truth. Edit it in PowerPoint. Speaker notes are in the file.

## Where the numbers come from

Results on the example slides come from the offline mapper in `calm-hub-extensions/compliance` in the Architecture as Code repository. Commit `4624b2224` on branch `4017-compliance-manager-phase2`, rule set `0.1.0`, CCC `core/core/v2026.11`.

Run from the repository root:

```sh
npm run --silent offline-report --workspace calm-hub-extensions/compliance -- <assessment file>
```

| Slides | Architecture | Assessment file | Result |
| --- | --- | --- | --- |
| 7, 9 and 10 | `payments-api.architecture.json` | `submit-payment.stride.threat-model.decorator.json` | 3 Define new, 3 Undetermined, 4 Not applicable, 1 Unmapped threat |
| 11 | `4017-compliance-example-applicability.architecture.json` | `record-audit-event-applicability.decorator.json` | 2 Declared, 2 Reuse existing, 4 Undetermined, 12 Not applicable |

Fixture paths are under `calm-hub-extensions/compliance/fixtures/`. Slides 10 and 11 show a sample of the rows.

Other figures:

| Figure | Source |
| --- | --- |
| 81 tests pass | `npm test --workspace calm-hub-extensions/compliance` |
| 5 requirements, 15 skipped | `fixtures/ccc-rules/0.1.0.rule-set.json` |
| Phase status, open questions | [Implementation plan summary](../docs/implementation-plan-summary.md), [open questions](../docs/4017-open-questions.md) |
| PR status | [#4141](https://github.com/finos/architecture-as-code/pull/4141) and [#4212](https://github.com/finos/architecture-as-code/pull/4212), draft on 2026-12-24 |

When the mapper, the rule set or a fixture changes, run the commands again and update the slides.
