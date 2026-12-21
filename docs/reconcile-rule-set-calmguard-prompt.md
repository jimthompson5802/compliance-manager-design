# Reconcile `0.1.0.rule-set.json` with `FINOS-CCC.md` (calm-guard)

Analysis only. No file was changed. Compared on 2026-12-20.

## Sources

| File | Repository | Version | Link |
|---|---|---|---|
| Rule set: `calm-hub-extensions/compliance/fixtures/ccc-rules/0.1.0.rule-set.json` | `finos/architecture-as-code` | Branch `4017-compliance-manager` (local worktree) | Local file; no published link |
| Markdown: `calm-guard/skills/FINOS-CCC.md` | `finos/architecture-as-code` | Commit `812cc00f70021ae6c60fdfbfaa366626fd4c2a5f` | https://github.com/finos/architecture-as-code/blob/812cc00f70021ae6c60fdfbfaa366626fd4c2a5f/calm-guard/skills/FINOS-CCC.md |
| Catalog controls: `catalogs/core/core/controls.yaml` | `finos/common-cloud-controls` | Commit `56a388a18a6f2fdf13d933a0f9eddb16c8c9ccac` (release `core/core/v2026.11`, from the rule set's `catalog` block) | https://github.com/finos/common-cloud-controls/blob/56a388a18a6f2fdf13d933a0f9eddb16c8c9ccac/catalogs/core/core/controls.yaml |
| Catalog threats: `catalogs/core/core/threats.yaml` | `finos/common-cloud-controls` | Same commit | https://github.com/finos/common-cloud-controls/blob/56a388a18a6f2fdf13d933a0f9eddb16c8c9ccac/catalogs/core/core/threats.yaml |

## Summary

FINOS-CCC.md gives almost nothing that can improve the rule set. One change is worth making, and it comes from the pinned catalog, not the markdown.

## Why the markdown can't drive changes

The markdown uses a different ID scheme (`CCC-IAM-01`, `CCC-DPP-02`, `CCC-NET-08`, `CCC-LOG-01`). The rule set uses `CCC.Core.CN01`, `.AR01`, `TH01`. No markdown-style ID appears in the pinned `controls.yaml`. The markdown never mentions Core, CN, TH, AR or TLP levels. It looks like a general summary, and its source is unknown. Its IDs cannot be mapped to the catalog, so it cannot be used to add or rename requirements.

## Where the markdown helps

| # | Point | Action | Justification |
|---|---|---|---|
| 1 | Markdown says TLS 1.2+ (DPP-02). Rule set requires TLS 1.3. | Keep the rule set. Do not adopt the markdown. | Catalog `CN01.AR01` says "TLS 1.3 or higher". The markdown is wrong or out of date. |
| 2 | Markdown ties `rate-limiting` to service nodes (NET-08). `CN15.AR01` is `scope: node`, `type: service`. | No change. | Agrees. |
| 3 | Markdown ties `access-control` to nodes (IAM-02). `CN05.AR01` is `scope: node`, `type: service`. | No change. | Agrees. |
| 4 | Markdown ties `data-encryption` to database nodes, with classification "restricted". `CN02.AR01` is `type: database`, `data-classification: restricted`. | No change. | Agrees. |
| 5 | Markdown ties `audit-logging` to nodes (LOG-01). `CN04.AR02` is `scope: relationship`, `appliesWhen: {type: connects}`. | Consider `scope: node`, for example `type: service`. | Catalog `CN04.AR02` says "the **service** MUST log…". As written, the rule applies to every `connects` relationship, but its ID and guidance mention payment writes only. Rule engine and tests were not checked, so the effect of the change is unknown. |
| 6 | Markdown has protocol rules (HTTP, `ws://`, JDBC without TLS). `CN01.AR01` matches on `port-exposed` and `traffic-type: non-ssh` metadata. | No change recommended. | Not checked whether the engine can match on protocol. Catalog `CN01.AR01` is about exposed ports, not protocols. |

Points 5 and 6 are suggestions, not defects.

## One change from the catalog, not the markdown

The `repudiation` → `CCC.Core.TH07` → `CCC.Core.CN04` mapping does not match the catalog.

- **Catalog:** `TH07` ("Logs are Tampered With or Deleted") is cited by `CN09` ("Ensure Integrity of Access Logs") and `CN16`. `CN04` is cited by `TH01`, not `TH07`.
- **Markdown:** supports this reading. It treats "Log integrity and tamper protection" (LOG-02) as separate from "audit logging" (LOG-01).
- **Possible fix:** use `CN09` as the objective under `TH07`, with its title and objective text. Alternatively keep `CN04` and map it from `TH01`, as the catalog does.
- **Cost:** `CN09` has no requirement in the rule set. Add one, or skip it with a reason. If `CN04` under `TH07` is a deliberate demo choice, this is not a bug, but it is not what the catalog says.

## Already consistent with the catalog

- All five objective titles and objective texts match.
- All threat descriptions match word for word.
- Every `AR` ID of each objective is either a requirement or a skipped entry. None are missing or invented.
- TLP statements in the skipped reasons, spot-checked, are correct.
- Objective-to-threat links for `CN05` (`TH01`), `CN15` (`TH12`) and `CN01` (`TH02`) match.

## Open question

Is `CN04` under `TH07` deliberate? If yes, only point 5 and optional wording changes remain. If no, the `TH07` fix is the most useful improvement found.
