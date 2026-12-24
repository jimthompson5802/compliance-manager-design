# CALM Hub compliance extension design

This repository contains the design, user stories, implementation plan, and example inputs for the CALM Hub compliance extension proposed in [FINOS issue #4017](https://github.com/finos/architecture-as-code/issues/4017). The extension implementation lives in `calm-hub-extensions/compliance` in the Architecture as Code repository.

The extension maps threats from the STRIDE assessment linked to a specific CALM architecture version to FINOS Common Cloud Controls (CCC) requirements. It uses the reviewed rule set `0.1.0`, pinned to the CCC Core catalog release `core/core/v2026.11`. The mapper checks which requirements apply to the affected elements and whether those elements declare matching controls. The design stores the analysis report and threat findings through CALM Hub's decorator API so architects can review the results and see findings on the architecture diagram.

## Project status

The [implementation plan summary](docs/implementation-plan-summary.md) records phases 0 and 1 as complete. These phases delivered the demo fixtures, reviewed rule set, mapper, versioned report schema, and offline runner. Phase 2 is next. It connects a **Run compliance analysis** action in CALM Hub to threat badges on the **Submit Payment** diagram. The plan limits this first integration to a local Hub until phase 3 adds publication safeguards.

## Documentation

| Document | Covers |
| --- | --- |
| [Proposed design](docs/4017-proposed-design.md) | Hub integration, mapping outcomes, report format, and storage |
| [Architect user stories](docs/4017-compliance-user-stories.md) | Running an analysis, reviewing findings, and drafting controls |
| [Mapping rule set explanation](docs/mapping-rule-set-explanation.md) | How assessment classifications select CCC threats, objectives, and requirements |
| [Detailed implementation plan](docs/4017-compliance-plan.md) | Phase tasks, acceptance criteria, and local build and test commands |
| [Development notes](dev-setup.md) and [stacked PR workflow](setup-stacked-prs.md) | Phase approvals, progress tracking, and branch setup |
| [Presentations](presentations/README.md) | The MVP-1 overview deck for CALM maintainers, and where its numbers come from |

## Example files

The repository includes a [sample CALM architecture](architecture/4017-compliance-example.architecture.json), an [audit logging configuration](controls-config/audit-api/administrative-audit-logging.json), and a [URL map](url-mapping.json) that references fixture files in a sibling worktree. The [legacy YAML mapping rules](ccc-rules/4017-ccc-mapping-rules.yaml) document an earlier design and are unused by the current mapper.
